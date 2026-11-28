/// Minimal runtime configuration that cannot live in a `.env` file.
///
/// All environment *values* (Supabase URL/key, currency, support contacts)
/// are read directly via `String.fromEnvironment(...)` at their call sites,
/// sourced from `--dart-define-from-file=.env`.
class AppConfig {
  static bool _forceDemoModeForTesting = false;
  static bool? _runtimeDemoMode;

  static void setForceDemoModeForTesting(bool value) {
    _forceDemoModeForTesting = value;
  }

  /// Settings-driven override. `null` restores the compile-time fallback, so
  /// builds without credentials still boot into demo mode instead of showing
  /// an empty, unusable app.
  static void setRuntimeDemoMode(bool? value) {
    _runtimeDemoMode = value;
  }

  static bool? get runtimeDemoMode => _runtimeDemoMode;

  static bool get isDemoMode {
    if (_forceDemoModeForTesting) return true;
    if (_runtimeDemoMode != null) return _runtimeDemoMode!;
    const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    return anonKey.trim().isEmpty ||
        anonKey.contains('demo-anon-key') ||
        anonKey.contains('your-anon-key');
  }
}