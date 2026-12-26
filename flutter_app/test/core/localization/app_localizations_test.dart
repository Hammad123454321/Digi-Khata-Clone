import 'package:enshaal_khata/core/localization/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final urdu = AppLocalizations(const Locale('ur'));
  final arabic = AppLocalizations(const Locale('ar'));

  test('every English text has an Urdu and an Arabic version', () {
    final english = AppLocalizations.keysFor('en');
    expect(english, isNotEmpty);
    for (final language in ['ur', 'ar']) {
      expect(
        english.difference(AppLocalizations.keysFor(language)),
        isEmpty,
        reason: '$language is missing these keys',
      );
    }
  });

  test('an unknown key still returns the key', () {
    expect(urdu.translate('no_such_key'), 'no_such_key');
  });

  test('tab and bill labels are translated', () {
    expect(urdu.sale, 'فروخت');
    expect(urdu.money, 'رقم');
    expect(urdu.bill, 'بل');
  });

  test('no translation is corrupted to question marks', () {
    for (final loc in [urdu, arabic]) {
      for (final key in ['search_customers', 'filter_all', 'online_required']) {
        expect(loc.translate(key), isNot(contains('??')), reason: key);
      }
    }
  });
}
