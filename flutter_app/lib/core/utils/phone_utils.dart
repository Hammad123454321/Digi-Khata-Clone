/// Helpers for normalizing and validating Pakistani mobile numbers.
class PhoneUtils {
  PhoneUtils._();

  /// Normalizes a Pakistani mobile number to the `92XXXXXXXXXX` form
  /// (12 digits, no `+`).
  ///
  /// Accepts common user inputs:
  /// - `+92 312 4287874`
  /// - `0092-312-4287874`
  /// - `923124287874`
  /// - `03124287874`
  /// - `3124287874`
  ///
  /// Returns `null` when the input can't be turned into a valid PK mobile
  /// number (PK mobile subscriber numbers are 10 digits and start with `3`).
  static String? normalizePk(String? input) {
    if (input == null) return null;
    var digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return null;

    if (digits.startsWith('0092')) {
      digits = digits.substring(4);
    } else if (digits.startsWith('92')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }

    if (digits.length != 10 || !digits.startsWith('3')) return null;
    return '92$digits';
  }

  /// Whether [input] can be normalized to a valid PK mobile number.
  static bool isValidPk(String? input) => normalizePk(input) != null;
}
