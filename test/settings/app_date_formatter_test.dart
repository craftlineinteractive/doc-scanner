import 'package:docscanner/features/settings/domain/app_date_formatter.dart';
import 'package:docscanner/features/settings/domain/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';

AppDateFormatter _f(SettingsDateTimeFormat format) => AppDateFormatter(format);

/// Wall clock of a zone whose offset from UTC depends on the moment.
DateTime Function(DateTime) _zone(Duration Function(DateTime utc) offset) =>
    (DateTime value) {
      final DateTime utc = value.toUtc();
      final DateTime wall = utc.add(offset(utc));
      return DateTime(
        wall.year, wall.month, wall.day, wall.hour, wall.minute, //
      );
    };

void main() {
  final DateTime now = DateTime(2026, 11, 4, 9, 30);
  final AppDateFormatter one = _f(SettingsDateTimeFormat.format1);

  test('every choice writes date and time its own way', () {
    final DateTime at = DateTime(2026, 3, 5, 14, 5);
    expect(
      <String>[
        for (final SettingsDateTimeFormat f in SettingsDateTimeFormat.values)
          '${_f(f).date(at)} | ${_f(f).time(at)}',
      ],
      <String>[
        '5 Mar 2026 | 2:05 PM',
        '05/03/2026 | 14:05',
        '2026-03-05 | 14:05',
        'Mar 5, 2026 | 2:05 PM',
      ],
    );
  });

  test('the example in Settings matches what the app shows', () {
    final DateTime sample = DateTime(2026, 10, 10);
    for (final SettingsDateTimeFormat f in SettingsDateTimeFormat.values) {
      expect(f.label, startsWith(_f(f).date(sample)), reason: f.name);
    }
  });

  test('midnight and noon in 12 and 24 hours', () {
    final AppDateFormatter two = _f(SettingsDateTimeFormat.format2);
    final Map<DateTime, (String, String)> cases =
        <DateTime, (String, String)>{
          DateTime(2026, 1, 1): ('12:00 AM', '00:00'),
          DateTime(2026, 1, 1, 0, 59): ('12:59 AM', '00:59'),
          DateTime(2026, 1, 1, 11, 59): ('11:59 AM', '11:59'),
          DateTime(2026, 1, 1, 12): ('12:00 PM', '12:00'),
          DateTime(2026, 1, 1, 13, 1): ('1:01 PM', '13:01'),
          DateTime(2026, 1, 1, 23, 59): ('11:59 PM', '23:59'),
        };
    cases.forEach((DateTime at, (String, String) expected) {
      expect((one.time(at), two.time(at)), expected);
    });
  });

  test('relative wording follows calendar days, then becomes a date', () {
    String at(int days) => one.relativeDate(
      DateTime(now.year, now.month, now.day - days, 23, 59),
      now: now.add(const Duration(hours: 14, minutes: 29, seconds: 59)),
    );
    expect(at(0), 'Today');
    expect(at(1), 'Yesterday');
    expect(at(2), '2 days ago');
    expect(at(6), '6 days ago');
    expect(at(7), '1 week ago');
    expect(at(13), '1 week ago');
    expect(at(14), '2 weeks ago');
    expect(at(29), '4 weeks ago');
    expect(at(30), '5 Oct 2026');
    // One minute before midnight is already yesterday one minute later.
    expect(
      one.relativeDate(
        DateTime(2026, 12, 31, 23, 59),
        now: DateTime(2027, 1, 1, 0, 1),
      ),
      'Yesterday',
    );
  });

  test('a year change shows the year on folder tiles', () {
    String folder(DateTime at, {int items = 4, AppDateFormatter? f}) =>
        (f ?? one).folderSummary(itemCount: items, lastModified: at, now: now);
    expect(folder(DateTime(2026, 10, 2)), '4 items · 02 Oct');
    expect(folder(DateTime(2025, 12, 31), items: 1), '1 item · 31 Dec 2025');
    expect(
      folder(
        DateTime(2026, 10, 2),
        f: _f(SettingsDateTimeFormat.format4),
      ),
      '4 items · Oct 2',
    );
  });

  test('future times: a small clock error, then the real date', () {
    expect(
      one.dateTime(now.add(const Duration(hours: 2)), now: now),
      'Just now',
    );
    expect(
      one.relativeDate(now.add(const Duration(days: 1)), now: now),
      'Just now',
    );
    expect(
      one.relativeDate(now.add(const Duration(days: 40)), now: now),
      '14 Dec 2026',
    );
    expect(
      one.dateTime(DateTime(2027, 2, 1, 8), now: now),
      '1 Feb 2027, 8:00 AM',
    );
  });

  test('unknown event times use the fallback', () {
    expect(one.event(null, now: now, fallback: 'Never'), 'Never');
    expect(one.event(now, now: now), 'Today, 9:30 AM');
  });

  test('the same moment reads differently in another time zone', () {
    final DateTime moment = DateTime.utc(2026, 12, 31, 20);
    AppDateFormatter inZone(Duration offset) => AppDateFormatter(
      SettingsDateTimeFormat.format2,
      toLocal: _zone((_) => offset),
    );
    final AppDateFormatter kolkata = inZone(
      const Duration(hours: 5, minutes: 30),
    );
    final AppDateFormatter newYork = inZone(const Duration(hours: -5));
    expect('${kolkata.date(moment)} ${kolkata.time(moment)}', '01/01/2027 01:30');
    expect('${newYork.date(moment)} ${newYork.time(moment)}', '31/12/2026 15:00');
    // "Today" also depends on where the phone is.
    final DateTime later = DateTime.utc(2027, 1, 1, 3);
    expect(kolkata.relativeDate(moment, now: later), 'Today');
    expect(newYork.relativeDate(moment, now: later), 'Today');
    expect(
      newYork.relativeDate(moment, now: DateTime.utc(2027, 1, 1, 6)),
      'Yesterday',
    );
  });

  test('daylight saving days of 23 and 25 hours still count as one day', () {
    // Berlin: 29 Mar 2026 has 23 hours, 25 Oct 2026 has 25.
    final AppDateFormatter berlin = AppDateFormatter(
      SettingsDateTimeFormat.format1,
      toLocal: _zone(
        (DateTime utc) =>
            utc.isBefore(DateTime.utc(2026, 3, 29, 1)) ||
                !utc.isBefore(DateTime.utc(2026, 10, 25, 1))
            ? const Duration(hours: 1)
            : const Duration(hours: 2),
      ),
    );
    // 28 Mar 23:30 to 30 Mar 00:10 is under 24 hours of real time plus a bit,
    // but two calendar days.
    expect(
      berlin.relativeDate(
        DateTime.utc(2026, 3, 28, 22, 30),
        now: DateTime.utc(2026, 3, 29, 22, 10),
      ),
      '2 days ago',
    );
    // 25 Oct 00:10 to 25 Oct 23:50 is 24 h 40 min on the same day.
    expect(
      berlin.relativeDate(
        DateTime.utc(2026, 10, 24, 22, 10),
        now: DateTime.utc(2026, 10, 25, 22, 50),
      ),
      'Today',
    );
  });
}
