import 'package:flutter_test/flutter_test.dart';
import 'package:enshaal_khata/core/network/log_redaction.dart';

void main() {
  test('credentials are masked, other values kept', () {
    final redacted = redactForLog({
      'Authorization': 'Bearer abc.def',
      'X-Business-Id': 'b1',
      'email': 'a@b.pk',
      'otp': '123456',
      'tokens': {'access_token': 'x', 'refresh_token': 'y', 'token_type': 'bearer'},
      'items': [
        {'pin': '1234', 'name': 'n'},
      ],
    }) as Map;

    expect(redacted['Authorization'], '***');
    expect(redacted['X-Business-Id'], 'b1');
    expect(redacted['email'], 'a@b.pk');
    expect(redacted['otp'], '***');
    expect(redacted['tokens'], {'access_token': '***', 'refresh_token': '***', 'token_type': 'bearer'});
    expect(redacted['items'], [
      {'pin': '***', 'name': 'n'},
    ]);
  });

  test('non-map values pass through', () {
    expect(redactForLog('plain'), 'plain');
    expect(redactForLog(null), isNull);
  });
}
