import 'package:adhan_dart/adhan_dart.dart';
import 'package:azkar_app/core/services/prayer_times_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Pinned reference times for 2026-12-12, taken from aladhan.com's
/// published table (fetched during the prayer-times audit). The four cities
/// cover the four methods the app relies on: Egyptian, Muslim World League
/// (used by most of the city list) and Umm al-Qura. Any regression in
/// method mapping, madhab, rounding or timezone handling moves these.
void main() {
  setUpAll(tzdata.initializeTimeZones);

  final service = PrayerTimeService();

  /// Asserts one city's six prayers against the reference wall-clock times
  /// (given as "HH:MM" in the city's own timezone), allowing one minute of
  /// rounding slack — aladhan and adhan both round to the nearest minute.
  void checkCity(String label, double lat, double lng, String iana,
      CalculationMethod method, Map<String, String> reference) {
    final loc = tz.getLocation(iana);
    // Local noon: the wall-clock day and the UTC day are identical in every
    // zone under test, so adhan cannot resolve the date to a neighbour day.
    final date = tz.TZDateTime(loc, 2026, 12, 12, 12);
    final t = service.getTimes(lat, lng,
        method: method, timezone: iana, date: date);
    final actual = <String, DateTime>{
      'fajr': t.fajr,
      'sunrise': t.sunrise,
      'dhuhr': t.dhuhr,
      'asr': t.asr,
      'maghrib': t.maghrib,
      'isha': t.isha,
    };
    reference.forEach((prayer, hhmm) {
      final parts = hhmm.split(':');
      final expected = tz.TZDateTime(loc, 2026, 12, 12,
          int.parse(parts[0]), int.parse(parts[1]));
      final got = tz.TZDateTime.from(actual[prayer]!.toUtc(), loc);
      expect(
        got.difference(expected).abs(),
        lessThanOrEqualTo(const Duration(minutes: 1)),
        reason: '$label $prayer: app=$got reference=$hhmm',
      );
    });
  }

  test('Cairo matches the aladhan Egyptian-method table', () {
    checkCity('Cairo', 30.0444, 31.2357, 'Africa/Cairo',
        CalculationMethod.egyptian, {
      'fajr': '05:09',
      'sunrise': '06:41',
      'dhuhr': '11:49',
      'asr': '14:38',
      'maghrib': '16:56',
      'isha': '18:19',
    });
  });

  test('Tokyo matches the aladhan Muslim World League table', () {
    checkCity('Tokyo', 35.6762, 139.6503, 'Asia/Tokyo',
        CalculationMethod.muslimWorldLeague, {
      'fajr': '05:10',
      'sunrise': '06:41',
      'dhuhr': '11:35',
      'asr': '14:11',
      'maghrib': '16:28',
      'isha': '17:55',
    });
  });

  test('London matches the aladhan Muslim World League table', () {
    checkCity('London', 51.5074, -0.1278, 'Europe/London',
        CalculationMethod.muslimWorldLeague, {
      'fajr': '05:53',
      'sunrise': '07:57',
      'dhuhr': '11:54',
      'asr': '13:36',
      'maghrib': '15:51',
      'isha': '17:48',
    });
  });

  test('Dubai matches the aladhan Umm al-Qura table', () {
    checkCity('Dubai', 25.2048, 55.2708, 'Asia/Dubai',
        CalculationMethod.ummAlQura, {
      'fajr': '05:31',
      'sunrise': '06:55',
      'dhuhr': '12:13',
      'asr': '15:11',
      'maghrib': '17:30',
      'isha': '19:00',
    });
  });
}
