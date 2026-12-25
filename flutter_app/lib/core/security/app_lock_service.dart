import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

/// Outcome of a PIN check.
class PinCheckResult {
  const PinCheckResult({required this.ok, this.lockedFor = Duration.zero});

  final bool ok;

  /// How long PIN entry stays blocked; zero when it is not.
  final Duration lockedFor;

  bool get isLocked => lockedFor > Duration.zero;
}

/// App Lock Service for PIN and Biometric Authentication
class AppLockService {
  AppLockService({
    required LocalAuthentication localAuth,
    required FlutterSecureStorage secureStorage,
    DateTime Function()? clock,
  })  : _localAuth = localAuth,
        _secureStorage = secureStorage,
        _clock = clock ?? DateTime.now;

  final LocalAuthentication _localAuth;
  final FlutterSecureStorage _secureStorage;
  final DateTime Function() _clock;
  static const String _pinKey = 'app_lock_pin_hash';
  static const String _failedAttemptsKey = 'app_lock_failed_attempts';
  static const String _lockedUntilKey = 'app_lock_locked_until';

  /// Wrong PINs allowed before entry is blocked.
  static const int freeAttempts = 5;

  /// First block; each further wrong PIN doubles it.
  static const Duration firstLockout = Duration(seconds: 30);
  static const Duration maxLockout = Duration(hours: 1);
  static const String _biometricEnabledKey = 'app_lock_biometric_enabled';
  static const String _lockEnabledKey = 'app_lock_enabled';

  /// Check if biometric authentication is available
  Future<bool> isBiometricAvailable() async {
    try {
      final isAvailable = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      return isAvailable && isDeviceSupported;
    } catch (e) {
      return false;
    }
  }

  /// Get available biometric types
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (e) {
      return [];
    }
  }

  /// Check if app lock is enabled
  Future<bool> isLockEnabled() async {
    final enabled = await _secureStorage.read(key: _lockEnabledKey);
    return enabled == 'true';
  }

  /// Enable/disable app lock
  Future<void> setLockEnabled(bool enabled) async {
    await _secureStorage.write(key: _lockEnabledKey, value: enabled.toString());
  }

  /// Check if biometric is enabled
  Future<bool> isBiometricEnabled() async {
    final enabled = await _secureStorage.read(key: _biometricEnabledKey);
    return enabled == 'true';
  }

  /// Enable/disable biometric authentication
  Future<void> setBiometricEnabled(bool enabled) async {
    await _secureStorage.write(
      key: _biometricEnabledKey,
      value: enabled.toString(),
    );
  }

  /// Set PIN
  Future<void> setPin(String pin) async {
    final hash = _hashPin(pin);
    await _secureStorage.write(key: _pinKey, value: hash);
    await _resetFailures();
    await setLockEnabled(true);
  }

  /// Time left before another PIN may be tried.
  Future<Duration> pinLockRemaining() async {
    final raw = await _secureStorage.read(key: _lockedUntilKey);
    final until = int.tryParse(raw ?? '');
    if (until == null) return Duration.zero;
    final remaining =
        DateTime.fromMillisecondsSinceEpoch(until).difference(_clock());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Check a PIN. After [freeAttempts] wrong PINs, entry is blocked for
  /// [firstLockout], doubling with every further miss. The count survives
  /// restarts, so closing the app does not reset it.
  Future<PinCheckResult> checkPin(String pin) async {
    final remaining = await pinLockRemaining();
    if (remaining > Duration.zero) {
      return PinCheckResult(ok: false, lockedFor: remaining);
    }

    final storedHash = await _secureStorage.read(key: _pinKey);
    if (storedHash != null && storedHash == _hashPin(pin)) {
      await _resetFailures();
      return const PinCheckResult(ok: true);
    }

    final failures = (int.tryParse(
                await _secureStorage.read(key: _failedAttemptsKey) ?? '') ??
            0) +
        1;
    await _secureStorage.write(key: _failedAttemptsKey, value: '$failures');
    if (failures < freeAttempts) {
      return const PinCheckResult(ok: false);
    }

    final doublings = failures - freeAttempts;
    var lockout = firstLockout * (1 << (doublings > 7 ? 7 : doublings));
    if (lockout > maxLockout) lockout = maxLockout;
    await _secureStorage.write(
      key: _lockedUntilKey,
      value: '${_clock().add(lockout).millisecondsSinceEpoch}',
    );
    return PinCheckResult(ok: false, lockedFor: lockout);
  }

  /// Verify PIN
  Future<bool> verifyPin(String pin) async => (await checkPin(pin)).ok;

  Future<void> _resetFailures() async {
    await _secureStorage.delete(key: _failedAttemptsKey);
    await _secureStorage.delete(key: _lockedUntilKey);
  }

  /// Check if PIN is set
  Future<bool> hasPin() async {
    final pinHash = await _secureStorage.read(key: _pinKey);
    return pinHash != null && pinHash.isNotEmpty;
  }

  /// Authenticate with biometric
  Future<bool> authenticateWithBiometric({
    String reason = 'Authenticate to unlock the app',
  }) async {
    try {
      final isAvailable = await isBiometricAvailable();
      if (!isAvailable) return false;

      return await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } catch (e) {
      return false;
    }
  }

  /// Authenticate (tries biometric first, then PIN)
  Future<bool> authenticate({
    String? pin,
    bool useBiometric = true,
  }) async {
    // Try biometric first if enabled and available
    if (useBiometric) {
      final biometricEnabled = await isBiometricEnabled();
      if (biometricEnabled) {
        final biometricAvailable = await isBiometricAvailable();
        if (biometricAvailable) {
          final biometricResult = await authenticateWithBiometric();
          if (biometricResult) return true;
        }
      }
    }

    // Fall back to PIN if provided
    if (pin != null) {
      return await verifyPin(pin);
    }

    return false;
  }

  /// Clear PIN (disable app lock)
  Future<void> clearPin() async {
    await _secureStorage.delete(key: _pinKey);
    await _resetFailures();
    await setLockEnabled(false);
  }

  /// Hash PIN for storage
  String _hashPin(String pin) {
    final bytes = utf8.encode(pin);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
}
