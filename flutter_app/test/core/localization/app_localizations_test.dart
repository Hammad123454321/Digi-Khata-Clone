import 'package:enshaal_khata/core/localization/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final urdu = AppLocalizations(const Locale('ur'));
  final arabic = AppLocalizations(const Locale('ar'));

  test('a key missing from a language falls back to English', () {
    // business_name_hint has no Urdu or Arabic entry.
    final english =
        AppLocalizations(const Locale('en')).translate('business_name_hint');
    expect(english, isNot('business_name_hint'));
    expect(urdu.translate('business_name_hint'), english);
    expect(arabic.translate('business_name_hint'), english);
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
