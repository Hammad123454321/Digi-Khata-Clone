import 'package:enshaal_khata/core/localization/app_localizations.dart';
import 'package:enshaal_khata/shared/utils/validators.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

void main() {
  final messages = reactiveValidationMessages(
    AppLocalizations(const Locale('en')),
  );

  test('a required field says so in words, not the error key', () {
    expect(
      messages[ValidationMessage.required]!(true),
      'This field is required',
    );
  });

  test('length limits name the limit', () {
    expect(
      messages[ValidationMessage.maxLength]!(
        {'requiredLength': 20, 'actualLength': 25},
      ),
      contains('20'),
    );
  });

  test('amount errors show the text the validator produced', () {
    expect(
      messages['amount']!('Amount must be greater than 0'),
      'Amount must be greater than 0',
    );
  });

  test('Urdu gets Urdu text', () {
    final urdu = reactiveValidationMessages(
      AppLocalizations(const Locale('ur')),
    );
    expect(
      urdu[ValidationMessage.required]!(true),
      isNot(contains('required')),
    );
  });
}
