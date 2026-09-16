import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../../core/analytics/analytics_service.dart';
import '../../../core/di/injection.dart';
import '../../../core/errors/failures.dart';
import '../../../core/utils/result.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../shared/models/auth_response_model.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// User-friendly (message, errorKey) pair derived from a [Failure].
typedef _Feedback = ({String message, String errorKey});

/// Authentication BLoC
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required AuthRepository authRepository,
  })  : _authRepository = authRepository,
        super(const AuthInitial()) {
    on<RequestOtpEvent>(_onRequestOtp);
    on<VerifyOtpEvent>(_onVerifyOtp);
    on<RefreshTokenEvent>(_onRefreshToken);
    on<SetPinEvent>(_onSetPin);
    on<VerifyPinEvent>(_onVerifyPin);
    on<CheckAuthStatusEvent>(_onCheckAuthStatus);
    on<LogoutEvent>(_onLogout);
  }

  final AuthRepository _authRepository;

  Future<void> _onRequestOtp(
    RequestOtpEvent event,
    Emitter<AuthState> emit,
  ) async {
    // Don't emit loading if we're already in OtpRequested state for the same email
    if (state is OtpRequested && (state as OtpRequested).email == event.email) {
      return; // Already requested OTP for this email
    }

    emit(const AuthLoading());
    try {
      final result = await _authRepository.requestOtp(event.email);
      switch (result) {
        case Success():
          emit(OtpRequested(event.email));
        case FailureResult(:final failure):
          getIt<AnalyticsService>()
              .trackError('auth.requestOtp', failure.message ?? 'failure', null);
          final fb = _feedbackFor(
            failure,
            validationMessage: 'Please enter a valid email address.',
            validationKey: 'invalid_email_address',
            genericMessage: 'Unable to send OTP. Please try again.',
            genericKey: 'failed_to_send_otp',
          );
          emit(AuthError(fb.message, errorKey: fb.errorKey));
      }
    } catch (e, st) {
      getIt<AnalyticsService>().trackError('auth.requestOtp', e, st);
      emit(const AuthError(
        'Unable to send OTP. Please try again.',
        errorKey: 'failed_to_send_otp',
      ));
    }
  }

  Future<void> _onVerifyOtp(
    VerifyOtpEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final result = await _authRepository.verifyOtp(
        email: event.email,
        otp: event.otp,
        deviceId: event.deviceId,
        deviceName: event.deviceName,
      );
      switch (result) {
        case Success(:final data):
          emit(AuthAuthenticated(authResponse: data));
        case FailureResult(:final failure):
          getIt<AnalyticsService>()
              .trackError('auth.verifyOtp', failure.message ?? 'failure', null);
          final fb = _feedbackFor(
            failure,
            validationMessage:
                'Invalid or expired code. Please check and try again.',
            validationKey: 'invalid_otp_code',
            authMessage: 'Invalid or expired code. Please check and try again.',
            authKey: 'invalid_otp_code',
            genericMessage: 'Unable to verify OTP. Please try again.',
            genericKey: 'failed_to_verify_otp',
          );
          emit(AuthError(fb.message, errorKey: fb.errorKey));
      }
    } catch (e, st) {
      getIt<AnalyticsService>().trackError('auth.verifyOtp', e, st);
      emit(const AuthError(
        'Unable to verify OTP. Please try again.',
        errorKey: 'failed_to_verify_otp',
      ));
    }
  }

  Future<void> _onRefreshToken(
    RefreshTokenEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await _authRepository.refreshToken();
    switch (result) {
      case Success():
        emit(const AuthUnauthenticated());
      case FailureResult(:final failure):
        getIt<AnalyticsService>()
            .trackError('auth.refreshToken', failure.message ?? 'failure', null);
        emit(const AuthError(
          'Session expired. Please sign in again.',
          errorKey: 'failed_to_refresh_token',
        ));
        emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onSetPin(
    SetPinEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await _authRepository.setPin(event.pin);
    switch (result) {
      case Success():
        emit(const PinSet());
      case FailureResult(:final failure):
        getIt<AnalyticsService>()
            .trackError('auth.setPin', failure.message ?? 'failure', null);
        emit(const AuthError(
          'Unable to set PIN. Please try again.',
          errorKey: 'failed_to_set_pin',
        ));
    }
  }

  Future<void> _onVerifyPin(
    VerifyPinEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await _authRepository.verifyPin(event.pin);
    switch (result) {
      case Success(:final data):
        emit(PinVerified(data));
      case FailureResult(:final failure):
        getIt<AnalyticsService>()
            .trackError('auth.verifyPin', failure.message ?? 'failure', null);
        emit(const AuthError(
          'Unable to verify PIN. Please try again.',
          errorKey: 'failed_to_verify_pin',
        ));
    }
  }

  /// True only when a failed token refresh means the session itself is invalid
  /// (expired/revoked token, no access) — the only case where clearing local
  /// data is appropriate. Network/timeout/server failures are transient and
  /// must NOT trigger a destructive logout.
  static bool _isSessionInvalidFailure(Failure? failure) {
    return failure is AuthenticationFailure || failure is AuthorizationFailure;
  }

  Future<void> _onCheckAuthStatus(
    CheckAuthStatusEvent event,
    Emitter<AuthState> emit,
  ) async {
    // Don't emit loading if already in initial state (to avoid double loading)
    if (state is! AuthInitial) {
      emit(const AuthLoading());
    }

    try {
      final isAuthenticated = await _authRepository.isAuthenticated();
      final hasCachedSession = await _authRepository.hasCachedSession();
      final connectivity = await Connectivity().checkConnectivity();
      final isOnline = connectivity != ConnectivityResult.none;
      if (isAuthenticated) {
        // Validate persisted tokens when online to avoid entering the app
        // with stale/invalid sessions that will immediately 401 on APIs.
        // Only log out (which WIPES the local database) when the refresh fails
        // because the session is genuinely invalid — never on a transient
        // network/timeout/server error, which would otherwise destroy the
        // user's local khata and any unsynced offline writes.
        if (isOnline) {
          final refreshed = await _authRepository.refreshToken();
          if (refreshed.isFailure) {
            if (_isSessionInvalidFailure(refreshed.failureOrNull)) {
              await _authRepository.logout();
              emit(const AuthUnauthenticated());
              return;
            }
            // Transient failure: keep the cached session and continue offline.
          }
        }

        final user = await _authRepository.getCurrentUser();
        // Create a minimal auth response for authenticated state
        if (user != null) {
          emit(
            AuthAuthenticated(
              authResponse: AuthResponseModel(
                accessToken: '',
                refreshToken: '',
                tokenType: 'bearer',
                user: user,
              ),
              user: user,
            ),
          );
        } else {
          emit(const AuthUnauthenticated());
        }
        return;
      }

      if (hasCachedSession) {
        if (isOnline) {
          final refreshed = await _authRepository.refreshToken();
          if (refreshed.isFailure) {
            if (_isSessionInvalidFailure(refreshed.failureOrNull)) {
              await _authRepository.logout();
              emit(const AuthUnauthenticated());
              return;
            }
            // Transient failure: keep the cached session and continue offline.
          }
        }

        final user = await _authRepository.getCurrentUser();
        if (user != null) {
          emit(AuthAuthenticated(
            authResponse: AuthResponseModel(
              accessToken: '',
              refreshToken: '',
              tokenType: 'bearer',
              user: user,
            ),
            user: user,
          ));
        } else {
          emit(const AuthUnauthenticated());
        }
      } else {
        emit(const AuthUnauthenticated());
      }
    } catch (e, st) {
      getIt<AnalyticsService>().trackError('auth.checkAuthStatus', e, st);
      // If there's an error checking auth status, assume unauthenticated
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onLogout(
    LogoutEvent event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.logout();
    emit(const AuthUnauthenticated());
  }

  /// Maps a [Failure] to a user-friendly message + localization key.
  ///
  /// Raw backend messages are never surfaced to the user — they're only sent
  /// to analytics. Validation/business and (optionally) auth failures get a
  /// caller-specific message; connectivity issues get standard messages;
  /// everything else falls back to [genericMessage].
  _Feedback _feedbackFor(
    Failure failure, {
    required String validationMessage,
    required String validationKey,
    required String genericMessage,
    required String genericKey,
    String? authMessage,
    String? authKey,
  }) {
    if (failure is ValidationFailure || failure is BusinessLogicFailure) {
      return (message: validationMessage, errorKey: validationKey);
    }
    if (authMessage != null &&
        authKey != null &&
        (failure is AuthenticationFailure || failure is AuthorizationFailure)) {
      return (message: authMessage, errorKey: authKey);
    }
    if (failure is NetworkFailure) {
      return (
        message: 'No internet connection. Please check and try again.',
        errorKey: 'no_internet_connection',
      );
    }
    if (failure is TimeoutFailure) {
      return (
        message: 'Request timed out. Please try again.',
        errorKey: 'request_timed_out',
      );
    }
    return (message: genericMessage, errorKey: genericKey);
  }
}
