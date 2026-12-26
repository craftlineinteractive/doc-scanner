import 'app_settings.dart';

const List<String> _months = <String>[
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _two(int value) => value.toString().padLeft(2, '0');

/// Whole calendar days from [earlier] to [later], negative when reversed.
///
/// Uses the dates only, so a 23 or 25 hour day still counts as one day.
int calendarDaysBetween(DateTime earlier, DateTime later) {
  final DateTime a = DateTime.utc(earlier.year, earlier.month, earlier.day);
  final DateTime b = DateTime.utc(later.year, later.month, later.day);
  return b.difference(a).inDays;
}

/// The only place in the app that turns a [DateTime] into text for people.
class AppDateFormatter {
  // Not const: a refreshed formatter must compare unequal so screens rebuild.
  AppDateFormatter(this.format, {DateTime Function(DateTime)? toLocal})
    : _toLocal = toLocal ?? _deviceLocal;

  final SettingsDateTimeFormat format;
  final DateTime Function(DateTime) _toLocal;

  // DateTime keeps the local fields it worked out first; a new one follows a
  // changed time zone.
  static DateTime _deviceLocal(DateTime value) =>
      DateTime.fromMicrosecondsSinceEpoch(value.microsecondsSinceEpoch);

  /// Full date, such as "10 Oct 2026".
  String date(DateTime value) {
    final DateTime d = _toLocal(value);
    final String month = _months[d.month - 1];
    return switch (format) {
      SettingsDateTimeFormat.format1 => '${d.day} $month ${d.year}',
      SettingsDateTimeFormat.format2 =>
        '${_two(d.day)}/${_two(d.month)}/${d.year}',
      SettingsDateTimeFormat.format3 =>
        '${d.year}-${_two(d.month)}-${_two(d.day)}',
      SettingsDateTimeFormat.format4 => '$month ${d.day}, ${d.year}',
    };
  }

  /// Time in 12 or 24 hours, such as "2:05 PM" or "14:05".
  String time(DateTime value) {
    final DateTime d = _toLocal(value);
    final bool twelveHour =
        format == SettingsDateTimeFormat.format1 ||
        format == SettingsDateTimeFormat.format4;
    if (!twelveHour) return '${_two(d.hour)}:${_two(d.minute)}';
    final int hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$hour:${_two(d.minute)} ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  /// Date for tight spaces: no year while it is the current one.
  String shortDate(DateTime value, {required DateTime now}) {
    final DateTime d = _toLocal(value);
    if (d.year != _toLocal(now).year) return date(value);
    final String month = _months[d.month - 1];
    return switch (format) {
      SettingsDateTimeFormat.format1 => '${_two(d.day)} $month',
      SettingsDateTimeFormat.format2 => '${_two(d.day)}/${_two(d.month)}',
      SettingsDateTimeFormat.format3 => date(value),
      SettingsDateTimeFormat.format4 => '$month ${d.day}',
    };
  }

  /// "Today", "3 days ago", "2 weeks ago", then the date from 30 days on.
  String relativeDate(DateTime value, {required DateTime now}) {
    final String? near = _nearDay(value, now);
    if (near != null) return near;
    final int days = calendarDaysBetween(_toLocal(value), _toLocal(now));
    if (days < 0 || days >= 30) return date(value);
    if (days < 7) return '$days days ago';
    final int weeks = days ~/ 7;
    return weeks == 1 ? '1 week ago' : '$weeks weeks ago';
  }

  /// "Today, 2:05 PM", "Yesterday, 2:05 PM", then date and time.
  String dateTime(DateTime value, {required DateTime now}) {
    final String? near = _nearDay(value, now);
    if (near == 'Just now') return near!;
    return '${near ?? date(value)}, ${time(value)}';
  }

  /// [dateTime] of a saved event, or [fallback] when its time is unknown.
  String event(DateTime? value, {required DateTime now, String fallback = ''}) =>
      value == null ? fallback : dateTime(value, now: now);

  /// Folder line such as "4 items · 12 Oct".
  String folderSummary({
    required int itemCount,
    required DateTime lastModified,
    required DateTime now,
  }) {
    final String unit = itemCount == 1 ? 'item' : 'items';
    return '$itemCount $unit · ${shortDate(lastModified, now: now)}';
  }

  String? _nearDay(DateTime value, DateTime now) {
    // Slightly ahead is a corrected clock, not a real future date.
    if (value.isAfter(now)) {
      return value.difference(now) <= const Duration(days: 1)
          ? 'Just now'
          : null;
    }
    return switch (calendarDaysBetween(_toLocal(value), _toLocal(now))) {
      0 => 'Today',
      1 => 'Yesterday',
      _ => null,
    };
  }
}
