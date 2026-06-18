import 'package:flutter/foundation.dart';

import '../core/supabase_config.dart';
import '../data/mock_database.dart';
import '../data/repositories.dart';
import '../data/serialization.dart';
import '../data/supabase_service.dart';
import '../models/models.dart';
import '../services/ai_service.dart';
import '../services/auth_service.dart';

/// Application façade: single ChangeNotifier exposing the repositories,
/// auth session and AI engine, plus mutating actions that screens call.
/// Screens `watch` this and rebuild after any mutation.
class AppState extends ChangeNotifier {
  AppState({Repositories? repo, SupabaseService? sync})
      : repo = repo ?? Repositories() {
    auth = AuthService(this.repo, sync: sync);
    ai = AiService(this.repo);
    auth.addListener(notifyListeners);
  }

  /// Builds an AppState wired to Supabase when credentials are configured at
  /// build time, otherwise the in-memory mock backend.
  factory AppState.create() {
    if (!SupabaseConfig.isConfigured) return AppState();
    final db = MockDatabase.instance;
    final sync = SupabaseService(db);
    return AppState(repo: Repositories(db: db, sync: sync), sync: sync);
  }

  final Repositories repo;
  late final AuthService auth;
  late final AiService ai;
  bool get usesSupabase => SupabaseConfig.isConfigured;

  AppUser? get me => auth.currentUser;

  // ---------------- Customer actions ----------------

  void toggleFavorite(String providerUserId) {
    final user = me;
    if (user == null) return;
    repo.toggleFavorite(user.id, providerUserId);
    notifyListeners();
  }

  Booking createBooking({
    required ProviderProfile provider,
    required Service service,
    required BookingType type,
    required DateTime scheduledAt,
    required String addressText,
    required String description,
    String notes = '',
    List<String> attachmentNames = const [],
  }) {
    final booking = repo.createBooking(
      customerUserId: me!.id,
      providerUserId: provider.userId,
      serviceId: service.id,
      type: type,
      scheduledAt: scheduledAt,
      addressText: addressText,
      description: description,
      notes: notes,
      attachmentNames: attachmentNames,
      price: type == BookingType.instant ? service.price : 0,
      aiSummary:
          description.isEmpty ? null : ai.summarizeRequest(description, userId: me!.id),
    );
    repo.notify(
      provider.userId,
      NotificationKind.booking,
      type == BookingType.instant ? 'New booking' : 'New quote request',
      '${me!.name}: ${booking.aiSummary ?? service.title}',
      routeTarget: '/bookings/${booking.id}',
    );
    notifyListeners();
    return booking;
  }

  Payment payForBooking(Booking booking, PaymentMethod method,
      {String? promoCode, double discount = 0}) {
    final payment = repo.recordPayment(
        booking: booking,
        method: method,
        promoCode: promoCode,
        discount: discount);
    repo.notify(booking.providerUserId, NotificationKind.payment,
        'Payment secured', 'Customer payment is held in escrow for ${booking.id}.');
    notifyListeners();
    return payment;
  }

  void submitReview(Review review) {
    final moderation = ai.moderate(review.comment);
    if (moderation.flagged) {
      review.flagged = true;
      review.aiModerationNote =
          '${moderation.reason}. Held for human review before publishing.';
      repo.logAi('review_moderation', review.comment,
          'Flagged: ${moderation.reason}');
    }
    repo.addReview(review);
    notifyListeners();
  }

  /// Persist an entity that a screen mutated in place. Pass the table name and
  /// the model's `toMap()` (see lib/data/serialization.dart). No-op in mock mode.
  void save(String table, Map<String, dynamic> row) => repo.persist(table, row);

  void cancelBooking(Booking booking, String reason) {
    repo.updateBookingStatus(booking, BookingStatus.cancelled,
        byUserId: me?.id, reason: reason);
    final other = me?.id == booking.customerUserId
        ? booking.providerUserId
        : booking.customerUserId;
    repo.notify(other, NotificationKind.booking, 'Booking cancelled',
        'Booking ${booking.id} was cancelled: $reason');
    notifyListeners();
  }

  void openDispute(Booking booking, String reason) {
    final dispute = Dispute(
      id: repo.db.nextId('dp'),
      bookingId: booking.id,
      openedByUserId: me!.id,
      status: DisputeStatus.open,
      reason: reason,
      createdAt: DateTime.now(),
    );
    repo.db.disputes.add(dispute);
    repo.persist('disputes', dispute.toMap());
    repo.updateBookingStatus(booking, BookingStatus.disputed, byUserId: me!.id);
    notifyListeners();
  }

  void openTicket(String subject, String body) {
    final ticket = SupportTicket(
      id: repo.db.nextId('tk'),
      userId: me!.id,
      subject: subject,
      body: body,
      status: TicketStatus.open,
      createdAt: DateTime.now(),
    );
    repo.db.supportTickets.add(ticket);
    repo.persist('support_tickets', ticket.toMap());
    notifyListeners();
  }

  // ---------------- Chat ----------------

  ChatMessage sendChat(ChatThread thread, String text) {
    final moderation = ai.moderate(text);
    final msg = repo.sendMessage(thread, me!.id, text,
        flagged: moderation.flagged, flagReason: moderation.reason);
    repo.notify(
      thread.otherUserId(me!.id),
      NotificationKind.message,
      'New message from ${me!.name}',
      text.length > 60 ? '${text.substring(0, 60)}…' : text,
      routeTarget: '/chat/${thread.id}',
    );
    notifyListeners();
    return msg;
  }

  // ---------------- Provider actions ----------------

  void respondToBooking(Booking booking, BookingStatus status) {
    repo.updateBookingStatus(booking, status, byUserId: me?.id);
    repo.notify(booking.customerUserId, NotificationKind.booking,
        'Booking ${status.label.toLowerCase()}',
        'Your booking is now: ${status.label}',
        routeTarget: '/bookings/${booking.id}');
    notifyListeners();
  }

  void sendQuote(Quote quote,
      {required double amount,
      required String scope,
      String duration = '',
      bool aiAssisted = false}) {
    repo.sendQuote(quote,
        amount: amount, scope: scope, duration: duration, aiAssisted: aiAssisted);
    notifyListeners();
  }

  void acceptQuote(Quote quote) {
    quote.status = QuoteStatus.accepted;
    quote.respondedAt = DateTime.now();
    repo.persist('quotes', quote.toMap());
    final booking = repo.bookingById(quote.bookingId);
    if (booking != null) {
      repo.updateBookingStatus(booking, BookingStatus.pendingConfirmation,
          byUserId: me?.id);
      repo.notify(quote.providerUserId, NotificationKind.booking,
          'Quote accepted', 'Your quote was accepted — confirm the booking.',
          routeTarget: '/bookings/${booking.id}');
    }
    notifyListeners();
  }

  void declineQuote(Quote quote) {
    quote.status = QuoteStatus.declined;
    quote.respondedAt = DateTime.now();
    repo.persist('quotes', quote.toMap());
    notifyListeners();
  }

  void requestVerification(String note) {
    final req = VerificationRequest(
      id: repo.db.nextId('vr'),
      providerUserId: me!.id,
      submittedAt: DateTime.now(),
      documentsNote: note,
    );
    repo.db.verificationRequests.add(req);
    repo.persist('verification_requests', req.toMap());
    final profile = repo.providerProfile(me!.id);
    if (profile != null) {
      profile.verification = VerificationStatus.pending;
      repo.persist('provider_profiles', profile.toMap());
    }
    notifyListeners();
  }

  // ---------------- Admin actions ----------------

  void adminAct(String action, String targetType, String targetId) {
    final entry = AdminAction(
      id: repo.db.nextId('aa'),
      adminUserId: me!.id,
      action: action,
      targetType: targetType,
      targetId: targetId,
      at: DateTime.now(),
    );
    repo.db.adminActions.add(entry);
    repo.persist('admin_actions', entry.toMap());
    notifyListeners();
  }

  void setSuspended(AppUser user, bool suspended) {
    user.suspended = suspended;
    repo.persist('users', user.toMap());
    adminAct(suspended ? 'suspended_user' : 'reinstated_user', 'user', user.id);
  }

  void resolveVerification(VerificationRequest req, bool approve) {
    req.status =
        approve ? VerificationStatus.verified : VerificationStatus.rejected;
    repo.persist('verification_requests', req.toMap());
    final profile = repo.providerProfile(req.providerUserId);
    if (profile != null) {
      profile.verification = req.status;
      repo.persist('provider_profiles', profile.toMap());
    }
    repo.notify(req.providerUserId, NotificationKind.system,
        approve ? 'Verification approved 🎉' : 'Verification rejected',
        approve
            ? 'Your profile now shows the verified badge.'
            : 'Please re-submit with complete documents.');
    adminAct(approve ? 'approved_verification' : 'rejected_verification',
        'provider', req.providerUserId);
  }

  void markAllNotificationsRead() {
    final user = me;
    if (user == null) return;
    for (final n in repo.notificationsFor(user.id)) {
      n.read = true;
      repo.persist('notifications', n.toMap());
    }
    notifyListeners();
  }

  /// Generic "something changed" hook for screens that mutate models directly.
  void touch() => notifyListeners();
}
