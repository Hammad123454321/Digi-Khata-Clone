import '../analytics/analytics_service.dart';
import '../di/injection.dart';

/// Crash-reporting facade.
///
/// The `sentry_flutter` package is currently disabled (Kotlin compat), so this
/// is a no-op shim that routes errors/messages into [AnalyticsService] (which
/// logs + buffers them). When Sentry is re-enabled, swap the bodies here for
/// real `Sentry.*` calls — the public API is intentionally stable so callers
/// don't change.
class SentryConfig {
  SentryConfig._();

  /// Initialize crash reporting. No-op until a backend is wired up.
  static Future<void> initialize() async {
    // Intentionally empty: AnalyticsService.initialize() already installs the
    // global FlutterError / PlatformDispatcher handlers.
  }

  /// Capture an exception.
  static Future<void> captureException(
    Object exception,
    StackTrace? stackTrace,
  ) async {
    getIt<AnalyticsService>().trackError('sentry.capture', exception, stackTrace);
  }

  /// Capture a message-level event.
  static Future<void> captureMessage(String message) async {
    getIt<AnalyticsService>().trackEvent('message', parameters: {'text': message});
  }

  /// Attach user context to subsequent events.
  static Future<void> setUser({String? id, String? email, String? username}) async {
    final analytics = getIt<AnalyticsService>();
    analytics.setUserProperty('user_id', id);
    analytics.setUserProperty('user_email', email);
    analytics.setUserProperty('user_name', username);
  }

  /// Clear user context (call on sign-out).
  static Future<void> clearUser() async {
    getIt<AnalyticsService>().clearUserContext();
  }
}
