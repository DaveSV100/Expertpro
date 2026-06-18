/// Supabase connection config.
///
/// Credentials are injected at build/run time so they never need to be
/// hard-coded into source control:
///
///   flutter run  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///                --dart-define=SUPABASE_ANON_KEY=eyJ...
///   flutter build web --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
///
/// The anon key is designed to be public (the database is protected by
/// Row-Level Security), so shipping it inside the web/app bundle is expected.
///
/// When no URL is provided the app falls back to the in-memory mock backend,
/// so it still compiles and runs offline / in tests.
class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// True when real Supabase credentials were supplied at build time.
  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
