import 'package:intl/intl.dart';

/// "12 Dec 2026 • 3:40 PM" for an entry, or just the date when the entry
/// only has a day: one picked from a calendar is stored at midnight, and
/// showing "12:00 AM" for it reads as a real time.
String formatEntryDateTime(
  DateTime date,
  DateFormat dateFormatter,
  DateFormat timeFormatter, {
  String separator = ' • ',
}) {
  final hasTime = date.hour != 0 ||
      date.minute != 0 ||
      date.second != 0 ||
      date.millisecond != 0;
  final day = dateFormatter.format(date);
  return hasTime ? '$day$separator${timeFormatter.format(date)}' : day;
}
