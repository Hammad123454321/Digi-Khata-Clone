import 'package:flutter_test/flutter_test.dart';
import 'package:enshaal_khata/core/constants/api_constants.dart';
import 'package:enshaal_khata/shared/utils/validators.dart';

void main() {
  group('Validators Tests', () {
    test('Phone validator - valid Pakistan number with country code', () {
      expect(AppValidators.phone('923001234567'), isNull);
    });

    test('Phone validator - valid Pakistan number with 03 prefix', () {
      expect(AppValidators.phone('03001234567'), isNull);
    });

    test('Phone validator - invalid short number', () {
      expect(AppValidators.phone('123'), isNotNull);
    });

    test('Phone validator - empty string', () {
      expect(AppValidators.phone(''), isNotNull);
    });

    test('OTP validator - valid 6 digits', () {
      expect(AppValidators.otp('123456'), isNull);
    });

    test('OTP validator - invalid length (5 digits)', () {
      expect(AppValidators.otp('12345'), isNotNull);
    });

    test('OTP validator - invalid characters', () {
      expect(AppValidators.otp('abcdef'), isNotNull);
    });

    test('Amount validator - valid positive number', () {
      expect(AppValidators.amount('100.50'), isNull);
    });

    test('Amount validator - zero is invalid', () {
      expect(AppValidators.amount('0'), isNotNull);
    });

    test('Amount validator - negative number is invalid', () {
      expect(AppValidators.amount('-10'), isNotNull);
    });

    test('Amount validator - non-numeric is invalid', () {
      expect(AppValidators.amount('abc'), isNotNull);
    });

    test('Required validator - non-empty string is valid', () {
      expect(AppValidators.required('test'), isNull);
    });

    test('Required validator - empty string is invalid', () {
      expect(AppValidators.required(''), isNotNull);
    });

    test('Email validator - valid email', () {
      expect(AppValidators.email('test@example.com'), isNull);
    });

    test('Email validator - invalid email format', () {
      expect(AppValidators.email('invalid-email'), isNotNull);
    });
  });

  group('API Constants Tests', () {
    test('Base URLs are defined', () {
      expect(ApiConstants.baseUrlDev, isNotEmpty);
      expect(ApiConstants.baseUrlProd, isNotEmpty);
    });

    test('API prefix is correct', () {
      expect(ApiConstants.apiPrefix, '/api/v1');
    });

    test('Endpoints are defined', () {
      expect(ApiConstants.requestOtp, isNotEmpty);
      expect(ApiConstants.verifyOtp, isNotEmpty);
      expect(ApiConstants.cashTransactions, isNotEmpty);
    });
  });
}

