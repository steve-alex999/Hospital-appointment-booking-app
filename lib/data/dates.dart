import 'package:intl/intl.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// `yyyy-MM-dd` for the local calendar day of [d].
String dayKeyOf(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime parseDayKey(String key) {
  final parts = key.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

/// Calendar-day maths that is safe across daylight-saving changes.
DateTime addDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

int daysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

/// "Fri 18 Dec"
String shortDay(DateTime d) => DateFormat('EEE d MMM').format(d);

/// "Friday 18 December 2026"
String longDay(DateTime d) => DateFormat('EEEE d MMMM y').format(d);

/// "December 2026"
String monthTitle(DateTime d) => DateFormat('MMMM y').format(d);

/// "9:40 am"
String clockTime(DateTime d) => DateFormat('h:mm a').format(d).toLowerCase();

/// "Today", "Tomorrow" or "Fri 18 Dec".
String friendlyDay(DateTime day, DateTime today) {
  final diff = daysBetween(today, day);
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  return shortDay(day);
}
