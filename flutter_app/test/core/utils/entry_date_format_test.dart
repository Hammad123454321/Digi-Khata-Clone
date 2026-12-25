import 'package:enshaal_khata/core/utils/entry_date_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  final day = DateFormat('d MMM y');
  final time = DateFormat.jm();

  test('a date-only entry shows no 12:00 AM', () {
    expect(
      formatEntryDateTime(DateTime(2026, 12, 12), day, time),
      '12 Dec 2026',
    );
  });

  test('an entry with a time shows it', () {
    expect(
      formatEntryDateTime(DateTime(2026, 12, 12, 15, 40), day, time),
      '12 Dec 2026 • ${time.format(DateTime(2026, 12, 12, 15, 40))}',
    );
  });

  test('a sale one minute after midnight keeps its time', () {
    expect(
      formatEntryDateTime(
        DateTime(2026, 12, 12, 0, 1),
        day,
        time,
        separator: ' - ',
      ),
      '12 Dec 2026 - ${time.format(DateTime(2026, 12, 12, 0, 1))}',
    );
  });
}
