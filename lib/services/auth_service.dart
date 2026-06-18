import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/repositories.dart';
import '../data/serialization.dart';
import '../data/supabase_service.dart';
import '../models/models.dart';

/// Session + authentication.
///
/// Runs in one of two modes:
///  - **Supabase mode** (when [sync] is provided): real email/password auth via
///    Supabase Auth. On a successful sign-in/up the full dataset is loaded into
///    the cache (RLS only grants reads to authenticated users, so the load must
///    happen after auth).
///  - **Mock mode** (when [sync] is null): the original in-memory auth, so the
///    app still runs offline and in tests.
class AuthService extends ChangeNotifier {
  AuthService(this._repo, {SupabaseService? sync}) : _sync = sync;

  final Repositories _repo;
  final SupabaseService? _sync;

  bool get _useSupabase => _sync != null;
  GoTrueClient get _auth => Supabase.instance.client.auth;

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;
  UserRole? get role => _currentUser?.role;

  /// Restore a persisted Supabase session on app start (keeps the user logged
  /// in across reloads). Returns true if a user was restored.
  Future<bool> restoreSession() async {
    if (!_useSupabase) return false;
    final session = _auth.currentSession;
    final authUser = _auth.currentUser;
    if (session == null || authUser == null) return false;
    try {
      await _sync!.loadAll();
      final user = _repo.userByEmail(authUser.email ?? '');
      if (user == null || user.suspended) {
        await _auth.signOut();
        return false;
      }
      _currentUser = user;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[auth] restoreSession failed: $e');
      return false;
    }
  }

  Future<String?> signIn(String email, String password) async {
    if (!_useSupabase) return _mockSignIn(email, password);
    try {
      final res =
          await _auth.signInWithPassword(email: email.trim(), password: password);
      if (res.user == null) return 'Could not sign in. Please try again.';
      await _sync!.loadAll();
      final user = _repo.userByEmail(email.trim());
      if (user == null) {
        await _auth.signOut();
        return 'No profile is linked to this account.';
      }
      if (user.suspended) {
        await _auth.signOut();
        return 'This account has been suspended. Contact support.';
      }
      _currentUser = user;
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Sign-in failed: $e';
    }
  }

  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (!_useSupabase) return _mockSignUp(name: name, email: email, password: password, role: role);
    if (password.length < 8) return 'Password must be at least 8 characters.';
    try {
      final res = await _auth.signUp(email: email.trim(), password: password);
      final authUser = res.user;
      if (authUser == null) {
        return 'Could not create the account. Email confirmation may be required.';
      }
      // Load existing data (catalog etc.) now that we're authenticated.
      await _sync!.loadAll();
      if (_repo.userByEmail(email.trim()) != null) {
        return 'An account with that email already exists.';
      }
      final user = AppUser(
        id: _repo.db.nextId('user'),
        email: email.trim(),
        password: '',
        role: role,
        name: name,
        createdAt: DateTime.now(),
        onboardingComplete: false,
      );
      _repo.db.users.add(user);
      final row = user.toMap()..['auth_id'] = authUser.id;
      _repo.persist('users', row);
      _createProfileFor(user, name, role);
      _currentUser = user;
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Sign-up failed: $e';
    }
  }

  void _createProfileFor(AppUser user, String name, UserRole role) {
    switch (role) {
      case UserRole.customer:
        final p = CustomerProfile(userId: user.id);
        _repo.db.customerProfiles.add(p);
        _repo.persist('customer_profiles', p.toMap());
      case UserRole.provider:
      case UserRole.company:
        final p = ProviderProfile(
            userId: user.id, headline: '', bio: '', categoryIds: []);
        _repo.db.providerProfiles.add(p);
        _repo.persist('provider_profiles', p.toMap());
        if (role == UserRole.company) {
          final c = CompanyProfile(
              userId: user.id, legalName: name, description: '');
          _repo.db.companyProfiles.add(c);
          _repo.persist('company_profiles', c.toMap());
        }
      case UserRole.admin:
        break;
    }
  }

  Future<String?> requestPasswordReset(String email) async {
    if (!_useSupabase) {
      return _repo.userByEmail(email) == null
          ? 'No account found for that email.'
          : null;
    }
    try {
      await _auth.resetPasswordForEmail(email.trim());
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }

  void completeOnboarding() {
    final user = _currentUser;
    if (user == null) return;
    user.onboardingComplete = true;
    _repo.persist('users', user.toMap());
    notifyListeners();
  }

  Future<void> signOut() async {
    if (_useSupabase) {
      await _auth.signOut();
    }
    _currentUser = null;
    notifyListeners();
  }

  /// Re-emit state (used after profile edits so listeners rebuild).
  void refresh() => notifyListeners();

  // --------------------------------------------------------------------------
  // Mock-mode fallbacks (original behaviour)
  // --------------------------------------------------------------------------
  String? _mockSignIn(String email, String password) {
    final user = _repo.userByEmail(email);
    if (user == null) return 'No account found for that email.';
    if (user.password != password) return 'Incorrect password.';
    if (user.suspended) {
      return 'This account has been suspended. Contact support.';
    }
    _currentUser = user;
    notifyListeners();
    return null;
  }

  String? _mockSignUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) {
    if (_repo.userByEmail(email) != null) {
      return 'An account with that email already exists.';
    }
    if (password.length < 8) return 'Password must be at least 8 characters.';
    final user = AppUser(
      id: _repo.db.nextId('user'),
      email: email,
      password: password,
      role: role,
      name: name,
      createdAt: DateTime.now(),
      onboardingComplete: false,
    );
    _repo.db.users.add(user);
    _createProfileFor(user, name, role);
    _currentUser = user;
    notifyListeners();
    return null;
  }
}
