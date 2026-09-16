import 'package:equatable/equatable.dart';

/// Authentication Events
abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class RequestOtpEvent extends AuthEvent {
  const RequestOtpEvent(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}

class VerifyOtpEvent extends AuthEvent {
  const VerifyOtpEvent({
    required this.email,
    required this.otp,
    required this.deviceId,
    this.deviceName,
  });

  final String email;
  final String otp;
  final String deviceId;
  final String? deviceName;

  @override
  List<Object?> get props => [email, otp, deviceId, deviceName];
}

class RefreshTokenEvent extends AuthEvent {
  const RefreshTokenEvent();
}

class SetPinEvent extends AuthEvent {
  const SetPinEvent(this.pin);

  final String pin;

  @override
  List<Object?> get props => [pin];
}

class VerifyPinEvent extends AuthEvent {
  const VerifyPinEvent(this.pin);

  final String pin;

  @override
  List<Object?> get props => [pin];
}

class CheckAuthStatusEvent extends AuthEvent {
  const CheckAuthStatusEvent();
}

class LogoutEvent extends AuthEvent {
  const LogoutEvent();
}
