import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

import '../di/injection.dart';

/// Analytics + error-reporting service.
///
/// Provides a single entry point for events, screen views, user context and
/// crash reports. Integrates with `logger` for local diagnostics in every
/// build. When a remote backend (Sentry, Crashlytics, Mixpanel) is wired up
/// later, replace the bodies of [_dispatchEvent] and [_dispatchError] — the
/// public API stays the same so callers don't change.
class AnalyticsService {
  AnalyticsService() : _logger = getIt<Logger>();

  final Logger _logger;
  final Map<String, Object?> _userContext = <String, Object?>{};
  final Queue<_LoggedError> _recentErrors = Queue<_LoggedError>();
  static const int _maxBufferedErrors = 50;

  bool _initialized = false;

  /// Install global error handlers. Call once from `main()` before
  /// `runApp(...)`.
  void initialize() {
    if (_initialized) return;
    _initialized = true;

    final previousFlutterHandler = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      trackError(
        'flutter.uncaught',
        details.exception,
        details.stack,
        context: {
          if (details.library != null) 'library': details.library,
          if (details.context != null) 'context': details.context.toString(),
        },
      );
      previousFlutterHandler?.call(details);
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      trackError('platform.uncaught', error, stack);
      return true;
    };
  }

  /// Track a screen view.
  void trackScreenView(String screenName, {Map<String, Object?>? parameters}) {
    _dispatchEvent('screen_view', {
      'screen': screenName,
      if (parameters != null) ...parameters,
    });
  }

  /// Track a named event with optional parameters.
  void trackEvent(String eventName, {Map<String, Object?>? parameters}) {
    _dispatchEvent(eventName, parameters);
  }

  /// Attach a user-level property (user id, business id, plan) used as
  /// context for every subsequent event/error.
  void setUserProperty(String name, Object? value) {
    if (value == null) {
      _userContext.remove(name);
    } else {
      _userContext[name] = value;
    }
    _logger.d('User property: $name = $value');
  }

  /// Clear all user context. Call on sign out.
  void clearUserContext() {
    _userContext.clear();
    _logger.d('User context cleared');
  }

  /// Track an error / caught exception. Safe to call from any layer.
  ///
  /// [label] is a short identifier of the call site (e.g. `auth.requestOtp`).
  /// [error] is the exception object (can be `Object`/`String`).
  /// [stackTrace] is optional and recommended.
  void trackError(
    String label,
    Object error,
    StackTrace? stackTrace, {
    Map<String, Object?>? context,
  }) {
    final entry = _LoggedError(
      label: label,
      error: error.toString(),
      stackTrace: stackTrace,
      occurredAt: DateTime.now(),
      context: {..._userContext, if (context != null) ...context},
    );

    _recentErrors.addLast(entry);
    while (_recentErrors.length > _maxBufferedErrors) {
      _recentErrors.removeFirst();
    }

    _dispatchError(entry);
  }

  /// Snapshot of recent errors for in-app support / diagnostics screens.
  List<LoggedErrorView> recentErrors() {
    return _recentErrors
        .map(
          (e) => LoggedErrorView(
            label: e.label,
            error: e.error,
            occurredAt: e.occurredAt,
            stackTrace: e.stackTrace?.toString(),
            context: Map.unmodifiable(e.context),
          ),
        )
        .toList(growable: false);
  }

  void _dispatchEvent(String name, Map<String, Object?>? parameters) {
    final payload = <String, Object?>{
      if (_userContext.isNotEmpty) ..._userContext,
      if (parameters != null) ...parameters,
    };
    _logger.i('event[$name] $payload');
    // TODO(analytics): forward to remote backend (Firebase/Mixpanel) here.
  }

  void _dispatchError(_LoggedError entry) {
    _logger.e(
      'error[${entry.label}] ${entry.error}',
      error: entry.error,
      stackTrace: entry.stackTrace,
    );
    // TODO(analytics): forward to crash reporter (Sentry/Crashlytics) here.
  }
}

class _LoggedError {
  _LoggedError({
    required this.label,
    required this.error,
    required this.stackTrace,
    required this.occurredAt,
    required this.context,
  });

  final String label;
  final String error;
  final StackTrace? stackTrace;
  final DateTime occurredAt;
  final Map<String, Object?> context;
}

/// Read-only view of a buffered error for UI/support tooling.
class LoggedErrorView {
  const LoggedErrorView({
    required this.label,
    required this.error,
    required this.occurredAt,
    required this.stackTrace,
    required this.context,
  });

  final String label;
  final String error;
  final DateTime occurredAt;
  final String? stackTrace;
  final Map<String, Object?> context;
}
