/// Reads secrets from compile-time environment variables passed via
/// `--dart-define`, e.g.:
///
///   flutter run \
///     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=eyJ...
///
/// Never hardcode these values in source, and never commit a
/// `--dart-define-from-file` json containing real keys — add it to
/// .gitignore. The Supabase anon key is safe to ship in a compiled app
/// (it's designed to be public; Row Level Security is what actually
/// protects your data), but keeping it out of source control still
/// matters so it can be rotated per-environment (dev/staging/prod)
/// without a code change.
class Env {
  const Env._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const backendUrl = String.fromEnvironment('BACKEND_URL');

  /// Call once at startup (see main.dart) to fail fast with a clear
  /// message instead of a confusing Supabase SDK error two layers down.
  static void assertConfigured() {
    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      throw StateError(
        'Missing SUPABASE_URL / SUPABASE_ANON_KEY. Run with '
        '--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...',
      );
    }
  }
}
