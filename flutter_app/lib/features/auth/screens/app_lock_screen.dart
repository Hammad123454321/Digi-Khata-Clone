import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/di/injection.dart';
import '../../../core/security/app_lock_service.dart';
import '../../../core/localization/app_localizations.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({
    super.key,
    this.onUnlocked,
  });

  final VoidCallback? onUnlocked;

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final List<String> _enteredPin = [];
  late final AppLockService _appLockService = getIt<AppLockService>();

  @override
  void initState() {
    super.initState();
    // The availability check must finish first: the auto prompt reads it.
    _checkBiometric().then((_) => _tryBiometricAuth());
    _appLockService.pinLockRemaining().then(_startLockCountdown);
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    super.dispose();
  }

  bool _isAuthenticating = false;
  String? _errorMessage;
  bool _biometricAvailable = false;
  Duration _lockRemaining = Duration.zero;
  Timer? _lockTimer;

  bool get _isPinLocked => _lockRemaining > Duration.zero;

  /// Blocks the keypad and counts down after too many wrong PINs.
  void _startLockCountdown(Duration remaining) {
    _lockTimer?.cancel();
    if (!mounted || remaining <= Duration.zero) return;
    setState(() => _lockRemaining = remaining);
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      final next = _lockRemaining - const Duration(seconds: 1);
      setState(() {
        _lockRemaining = next.isNegative ? Duration.zero : next;
        if (!_isPinLocked) _errorMessage = null;
      });
      if (!_isPinLocked) timer.cancel();
    });
  }

  Future<void> _checkBiometric() async {
    final available = await _appLockService.isBiometricAvailable();
    final enabled = await _appLockService.isBiometricEnabled();
    if (!mounted) return;
    setState(() {
      _biometricAvailable = available && enabled;
    });
  }

  Future<void> _tryBiometricAuth() async {
    final biometricEnabled = await _appLockService.isBiometricEnabled();
    if (biometricEnabled && _biometricAvailable) {
      final result = await _appLockService.authenticateWithBiometric(
        reason: 'Unlock Enshaal Khata',
      );
      if (result && mounted) {
        widget.onUnlocked?.call();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(true);
        }
      }
    }
  }

  void _onPinDigitPressed(String digit) {
    if (_isPinLocked || _isAuthenticating) return;
    if (_enteredPin.length < 4) {
      setState(() {
        _enteredPin.add(digit);
        _errorMessage = null;
      });

      if (_enteredPin.length == 4) {
        _verifyPin();
      }
    }
  }

  void _onBackspace() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin.removeLast();
        _errorMessage = null;
      });
    }
  }

  Future<void> _verifyPin() async {
    setState(() => _isAuthenticating = true);

    final pin = _enteredPin.join();
    final result = await _appLockService.checkPin(pin);
    if (!mounted) return;

    if (result.ok) {
      if (mounted) {
        widget.onUnlocked?.call();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(true);
        }
      }
    } else {
      setState(() {
        _enteredPin.clear();
        _errorMessage = AppLocalizations.of(context)!.incorrectPin;
        _isAuthenticating = false;
      });
      _startLockCountdown(result.lockedFor);
      HapticFeedback.vibrate();
    }
  }

  /// The PIN cannot be recovered, so the way back in is to sign in again by
  /// email code. The PIN is cleared first: it outlives the session otherwise.
  Future<void> _onForgotPin() async {
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(loc.forgotPin),
        content: Text(loc.forgotPinMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(loc.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(loc.logout),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _appLockService.clearPin();
    if (!mounted) return;
    context.read<AuthBloc>().add(const LogoutEvent());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context)!;
    // Match screenshot color - reddish brown
    const pinColor = Color(0xFF8B4513);

    // Unlocking is the only way past this screen, including when it is
    // pushed over the app on resume.
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor:
            const Color(0xFF2C2C2C), // Dark gray background from screenshot
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  const SizedBox(height: kMinInteractiveDimension),
                  const SizedBox(height: 20),
                  Icon(
                    Icons.lock_outline,
                    size: 64,
                    color: pinColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    loc.enterLoginPin,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      4,
                      (index) => Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: index < _enteredPin.length
                              ? pinColor
                              : pinColor.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: _onForgotPin,
                    child: Text(
                      loc.forgotPin,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: pinColor,
                      ),
                    ),
                  ),
                  if (_isPinLocked || _errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _isPinLocked
                          ? loc.pinLockedWait.replaceAll(
                              '{seconds}',
                              '${_lockRemaining.inSeconds + 1}',
                            )
                          : _errorMessage!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _PinButton('1', _onPinDigitPressed, pinColor),
                            _PinButton('2', _onPinDigitPressed, pinColor),
                            _PinButton('3', _onPinDigitPressed, pinColor),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _PinButton('4', _onPinDigitPressed, pinColor),
                            _PinButton('5', _onPinDigitPressed, pinColor),
                            _PinButton('6', _onPinDigitPressed, pinColor),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _PinButton('7', _onPinDigitPressed, pinColor),
                            _PinButton('8', _onPinDigitPressed, pinColor),
                            _PinButton('9', _onPinDigitPressed, pinColor),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(width: 72, height: 72),
                            _PinButton('0', _onPinDigitPressed, pinColor),
                            _BackspaceButton(_onBackspace, pinColor),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_biometricAvailable) ...[
                    const SizedBox(height: 16),
                    IconButton(
                      icon: const Icon(Icons.fingerprint, size: 40),
                      color: theme.colorScheme.primary,
                      onPressed: _tryBiometricAuth,
                    ),
                    Text(
                      loc.useBiometric,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
              if (_isAuthenticating)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.3),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: theme.shadowColor.withValues(alpha: 0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  const Color(0xFFE24B2D),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              loc.verifying,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinButton extends StatelessWidget {
  const _PinButton(this.digit, this.onPressed, this.color);

  final String digit;
  final ValueChanged<String> onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(6),
      width: 72,
      height: 72,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onPressed(digit),
          borderRadius: BorderRadius.circular(36),
          child: Center(
            child: Text(
              digit,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BackspaceButton extends StatelessWidget {
  const _BackspaceButton(this.onPressed, this.color);

  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(6),
      width: 72,
      height: 72,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(36),
          child: Center(
            child: Icon(
              Icons.backspace,
              color: color,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}
