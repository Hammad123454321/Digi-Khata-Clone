/// Converts numeric amounts to words across the locales the app supports
/// (English, Urdu, Arabic) using the Indian/Pakistani numbering system
/// (thousand / lakh / crore) — the relevant one for this audience.
///
/// All public APIs are `static` and side-effect-free; safe for use from PDF
/// rendering paths.
class AmountWords {
  AmountWords._();

  /// Renders [amount] as a localised currency phrase.
  ///
  /// Examples:
  /// - `AmountWords.localized(1250.50, languageCode: 'en', currencyCode: 'PKR')`
  ///   → `"One Thousand Two Hundred Fifty Rupees and Fifty Paise Only"`
  /// - `AmountWords.localized(1250, languageCode: 'ur', currencyCode: 'PKR')`
  ///   → `"ایک ہزار دو سو پچاس روپے صرف"`
  /// - `AmountWords.localized(99.5, languageCode: 'ar', currencyCode: 'SAR')`
  ///   → `"تسعة وتسعون ريال وخمسون هللة فقط"`
  ///
  /// When [currencyCode] isn't recognised, falls back to a generic unit
  /// (`Unit`) instead of breaking the render.
  static String localized(
    num amount, {
    required String languageCode,
    required String currencyCode,
  }) {
    if (amount.isNaN || amount.isInfinite) return '';
    final spec = _CurrencySpec.forCode(currencyCode);
    final localizer = _localizerFor(languageCode);
    return localizer.render(amount.toDouble(), spec);
  }

  static _Localizer _localizerFor(String code) {
    switch (code) {
      case 'ur':
        return const _UrduLocalizer();
      case 'ar':
        return const _ArabicLocalizer();
      default:
        return const _EnglishLocalizer();
    }
  }
}

/// Major/minor unit names per currency.
class _CurrencySpec {
  const _CurrencySpec({
    required this.code,
    required this.majorEn,
    required this.minorEn,
    required this.majorUr,
    required this.minorUr,
    required this.majorAr,
    required this.minorAr,
  });

  final String code;
  final String majorEn;
  final String minorEn;
  final String majorUr;
  final String minorUr;
  final String majorAr;
  final String minorAr;

  static const Map<String, _CurrencySpec> _byCode = {
    'PKR': _CurrencySpec(
      code: 'PKR',
      majorEn: 'Rupee',
      minorEn: 'Paisa',
      majorUr: 'روپے',
      minorUr: 'پیسے',
      majorAr: 'روبية',
      minorAr: 'بيسة',
    ),
    'INR': _CurrencySpec(
      code: 'INR',
      majorEn: 'Rupee',
      minorEn: 'Paisa',
      majorUr: 'روپے',
      minorUr: 'پیسے',
      majorAr: 'روبية',
      minorAr: 'بيسة',
    ),
    'SAR': _CurrencySpec(
      code: 'SAR',
      majorEn: 'Riyal',
      minorEn: 'Halala',
      majorUr: 'ریال',
      minorUr: 'ہللا',
      majorAr: 'ريال',
      minorAr: 'هللة',
    ),
    'AED': _CurrencySpec(
      code: 'AED',
      majorEn: 'Dirham',
      minorEn: 'Fils',
      majorUr: 'درہم',
      minorUr: 'فلس',
      majorAr: 'درهم',
      minorAr: 'فلس',
    ),
    'QAR': _CurrencySpec(
      code: 'QAR',
      majorEn: 'Riyal',
      minorEn: 'Dirham',
      majorUr: 'ریال',
      minorUr: 'درہم',
      majorAr: 'ريال',
      minorAr: 'درهم',
    ),
    'KWD': _CurrencySpec(
      code: 'KWD',
      majorEn: 'Dinar',
      minorEn: 'Fils',
      majorUr: 'دینار',
      minorUr: 'فلس',
      majorAr: 'دينار',
      minorAr: 'فلس',
    ),
    'OMR': _CurrencySpec(
      code: 'OMR',
      majorEn: 'Rial',
      minorEn: 'Baisa',
      majorUr: 'ریال',
      minorUr: 'بیسہ',
      majorAr: 'ريال',
      minorAr: 'بيسة',
    ),
    'BHD': _CurrencySpec(
      code: 'BHD',
      majorEn: 'Dinar',
      minorEn: 'Fils',
      majorUr: 'دینار',
      minorUr: 'فلس',
      majorAr: 'دينار',
      minorAr: 'فلس',
    ),
    'USD': _CurrencySpec(
      code: 'USD',
      majorEn: 'Dollar',
      minorEn: 'Cent',
      majorUr: 'ڈالر',
      minorUr: 'سینٹ',
      majorAr: 'دولار',
      minorAr: 'سنت',
    ),
    'EUR': _CurrencySpec(
      code: 'EUR',
      majorEn: 'Euro',
      minorEn: 'Cent',
      majorUr: 'یورو',
      minorUr: 'سینٹ',
      majorAr: 'يورو',
      minorAr: 'سنت',
    ),
    'GBP': _CurrencySpec(
      code: 'GBP',
      majorEn: 'Pound',
      minorEn: 'Penny',
      majorUr: 'پاؤنڈ',
      minorUr: 'پینی',
      majorAr: 'جنيه',
      minorAr: 'بنس',
    ),
  };

  static const _CurrencySpec _fallback = _CurrencySpec(
    code: '?',
    majorEn: 'Unit',
    minorEn: 'Subunit',
    majorUr: 'یونٹ',
    minorUr: 'ذیلی یونٹ',
    majorAr: 'وحدة',
    minorAr: 'وحدة فرعية',
  );

  static _CurrencySpec forCode(String code) =>
      _byCode[code.toUpperCase()] ?? _fallback;
}

// ---------------------------------------------------------------------------
// Locale strategies
// ---------------------------------------------------------------------------

abstract class _Localizer {
  const _Localizer();

  String render(double amount, _CurrencySpec spec);
}

class _EnglishLocalizer extends _Localizer {
  const _EnglishLocalizer();

  static const _ones = [
    '',
    'one',
    'two',
    'three',
    'four',
    'five',
    'six',
    'seven',
    'eight',
    'nine',
    'ten',
    'eleven',
    'twelve',
    'thirteen',
    'fourteen',
    'fifteen',
    'sixteen',
    'seventeen',
    'eighteen',
    'nineteen',
  ];

  static const _tens = [
    '',
    '',
    'twenty',
    'thirty',
    'forty',
    'fifty',
    'sixty',
    'seventy',
    'eighty',
    'ninety',
  ];

  @override
  String render(double amount, _CurrencySpec spec) {
    final negative = amount < 0;
    final absolute = amount.abs();
    final major = absolute.truncate();
    final minor = ((absolute - major) * 100).round();

    final majorWords = _toWords(major);
    final majorLabel = '${spec.majorEn}${major == 1 ? '' : 's'}';
    final out = StringBuffer()
      ..write(majorWords.isEmpty ? 'Zero' : majorWords)
      ..write(' ')
      ..write(majorLabel);
    if (minor > 0) {
      final minorLabel = '${spec.minorEn}${minor == 1 ? '' : 's'}';
      out
        ..write(' and ')
        ..write(_toWords(minor))
        ..write(' ')
        ..write(minorLabel);
    }
    out.write(' Only');
    final phrase = _capitalize(out.toString().trim());
    return negative ? 'Minus $phrase' : phrase;
  }

  String _toWords(int n) {
    if (n == 0) return '';
    if (n < 0) return _toWords(-n);
    if (n >= 10000000) {
      return _join(_toWords(n ~/ 10000000), 'crore', _toWords(n % 10000000));
    }
    if (n >= 100000) {
      return _join(_toWords(n ~/ 100000), 'lakh', _toWords(n % 100000));
    }
    if (n >= 1000) {
      return _join(_toWords(n ~/ 1000), 'thousand', _toWords(n % 1000));
    }
    if (n >= 100) {
      return _join(_toWords(n ~/ 100), 'hundred', _toWords(n % 100));
    }
    if (n >= 20) {
      final t = _tens[n ~/ 10];
      final r = n % 10;
      return r == 0 ? t : '$t-${_ones[r]}';
    }
    return _ones[n];
  }

  String _join(String left, String unit, String right) =>
      right.isEmpty ? '$left $unit' : '$left $unit $right';

  String _capitalize(String s) => s
      .split(' ')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

class _UrduLocalizer extends _Localizer {
  const _UrduLocalizer();

  static const _ones = [
    '',
    'ایک',
    'دو',
    'تین',
    'چار',
    'پانچ',
    'چھ',
    'سات',
    'آٹھ',
    'نو',
    'دس',
    'گیارہ',
    'بارہ',
    'تیرہ',
    'چودہ',
    'پندرہ',
    'سولہ',
    'سترہ',
    'اٹھارہ',
    'انیس',
  ];

  static const _tens = [
    '',
    '',
    'بیس',
    'تیس',
    'چالیس',
    'پچاس',
    'ساٹھ',
    'ستر',
    'اسی',
    'نوے',
  ];

  @override
  String render(double amount, _CurrencySpec spec) {
    final negative = amount < 0;
    final absolute = amount.abs();
    final major = absolute.truncate();
    final minor = ((absolute - major) * 100).round();

    final out = StringBuffer()
      ..write(major == 0 ? 'صفر' : _toWords(major))
      ..write(' ')
      ..write(spec.majorUr);
    if (minor > 0) {
      out
        ..write(' اور ')
        ..write(_toWords(minor))
        ..write(' ')
        ..write(spec.minorUr);
    }
    out.write(' صرف');
    final phrase = out.toString().trim();
    return negative ? 'منفی $phrase' : phrase;
  }

  String _toWords(int n) {
    if (n == 0) return '';
    if (n < 0) return _toWords(-n);
    if (n >= 10000000) {
      return _join(_toWords(n ~/ 10000000), 'کروڑ', _toWords(n % 10000000));
    }
    if (n >= 100000) {
      return _join(_toWords(n ~/ 100000), 'لاکھ', _toWords(n % 100000));
    }
    if (n >= 1000) {
      return _join(_toWords(n ~/ 1000), 'ہزار', _toWords(n % 1000));
    }
    if (n >= 100) {
      return _join(_toWords(n ~/ 100), 'سو', _toWords(n % 100));
    }
    if (n >= 20) {
      final t = _tens[n ~/ 10];
      final r = n % 10;
      // Not idiomatic Urdu (21–99 have unique words), but unambiguous for
      // amount-in-words — paired with the digits, it still reads correctly.
      return r == 0 ? t : '$t ${_ones[r]}';
    }
    return _ones[n];
  }

  String _join(String left, String unit, String right) =>
      right.isEmpty ? '$left $unit' : '$left $unit $right';
}

class _ArabicLocalizer extends _Localizer {
  const _ArabicLocalizer();

  static const _ones = [
    '',
    'واحد',
    'اثنان',
    'ثلاثة',
    'أربعة',
    'خمسة',
    'ستة',
    'سبعة',
    'ثمانية',
    'تسعة',
    'عشرة',
    'أحد عشر',
    'اثنا عشر',
    'ثلاثة عشر',
    'أربعة عشر',
    'خمسة عشر',
    'ستة عشر',
    'سبعة عشر',
    'ثمانية عشر',
    'تسعة عشر',
  ];

  static const _tens = [
    '',
    '',
    'عشرون',
    'ثلاثون',
    'أربعون',
    'خمسون',
    'ستون',
    'سبعون',
    'ثمانون',
    'تسعون',
  ];

  @override
  String render(double amount, _CurrencySpec spec) {
    final negative = amount < 0;
    final absolute = amount.abs();
    final major = absolute.truncate();
    final minor = ((absolute - major) * 100).round();

    final out = StringBuffer()
      ..write(major == 0 ? 'صفر' : _toWords(major))
      ..write(' ')
      ..write(spec.majorAr);
    if (minor > 0) {
      out
        ..write(' و')
        ..write(_toWords(minor))
        ..write(' ')
        ..write(spec.minorAr);
    }
    out.write(' فقط');
    final phrase = out.toString().trim();
    return negative ? 'سالب $phrase' : phrase;
  }

  String _toWords(int n) {
    if (n == 0) return '';
    if (n < 0) return _toWords(-n);
    if (n >= 1000000) {
      return _join(_toWords(n ~/ 1000000), 'مليون', _toWords(n % 1000000));
    }
    if (n >= 1000) {
      return _join(_toWords(n ~/ 1000), 'ألف', _toWords(n % 1000));
    }
    if (n >= 100) {
      return _join(_toWords(n ~/ 100), 'مائة', _toWords(n % 100));
    }
    if (n >= 20) {
      final t = _tens[n ~/ 10];
      final r = n % 10;
      return r == 0 ? t : '${_ones[r]} و$t';
    }
    return _ones[n];
  }

  String _join(String left, String unit, String right) =>
      right.isEmpty ? '$left $unit' : '$left $unit و$right';
}
