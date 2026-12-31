/// The hour when a new day starts. A log at 1am counts for the day before
const int dayStartHour = 2;

const _weekdays = [
  'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', //
];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Get the current day. Before 2am it is still the day before.
DateTime getCurrentDay([DateTime? now]) {
  now ??= DateTime.now();
  final day = now.hour < dayStartHour ? now.day - 1 : now.day;
  return DateTime(now.year, now.month, day);
}

/// Get the moment when the current day ends (the next 2am).
DateTime getNextDayStart(DateTime now) {
  final day = now.hour < dayStartHour ? now.day : now.day + 1;
  return DateTime(now.year, now.month, day, dayStartHour);
}

/// Move a date by whole calendar days. The result is always midnight.
/// Adding a Duration is wrong here, because a day with a clock change does
/// not have 24 hours.
DateTime addDays(DateTime date, int days) {
  return DateTime(date.year, date.month, date.day + days);
}

/// Format a date as YYYY-MM-DD for Firestore storage
String formatDateForStorage(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

/// Format a date for display (e.g., "Saturday, Jan 11")
String formatDisplayDate(DateTime date) {
  return '${_weekdays[date.weekday % 7]}, ${_months[date.month - 1]} ${date.day}';
}

/// Get the short weekday name (e.g., "Sat")
String formatWeekday(DateTime date) {
  return _weekdays[date.weekday % 7].substring(0, 3);
}

/// Get the start of the week (Sunday)
DateTime getWeekStart(DateTime date) => addDays(date, -(date.weekday % 7));

/// Get the end of the week (Saturday)
DateTime getWeekEnd(DateTime date) => addDays(getWeekStart(date), 6);
