import 'package:adhan_dart/adhan_dart.dart';
import 'package:azkar_app/core/services/prayer_times_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Polar day/night and white-night coverage.
///
/// adhan_dart's own polar strategy never activates (its acos guard returns
/// finite garbage instead of NaN), so the service's `resolvePolarTimes`
/// must keep every displayed prayer on the requested calendar day and in
/// order. The white-night cases are controls: they were already correct via
/// the high-latitude clamp and must not be disturbed.
void main() {
  setUpAll(tzdata.initializeTimeZones);

  final service = PrayerTimeService();

  /// Asserts the six displayed prayers land on the requested calendar day
  /// in [iana] and are strictly ordered from Fajr to Isha.
  void expectSane(String label, PrayerTimes times, String iana, int y, int m,
      int d) {
    final loc = tz.getLocation(iana);
    tz.TZDateTime wall(DateTime utc) =>
        tz.TZDateTime.from(utc.toUtc(), loc);
    final walls = <String, tz.TZDateTime>{
      'fajr': wall(times.fajr),
      'sunrise': wall(times.sunrise),
      'dhuhr': wall(times.dhuhr),
      'asr': wall(times.asr),
      'maghrib': wall(times.maghrib),
      'isha': wall(times.isha),
    };
    for (final e in walls.entries) {
      expect([e.value.year, e.value.month, e.value.day], [y, m, d],
          reason: '$label: ${e.key} landed on ${e.value}');
    }
    final order = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
    for (var i = 1; i < order.length; i++) {
      expect(walls[order[i]]!.isAfter(walls[order[i - 1]]!), isTrue,
          reason: '$label out of order: $walls');
    }
  }

  test('polar day: Tromsø midsummer stays on the requested day', () {
    // The raw adhan output for this date was weeks off: sunrise 30 May,
    // maghrib 14 July, fajr 6 June — the exact "wrong prayer times" bug.
    final loc = tz.getLocation('Europe/Oslo');
    final times = service.getTimes(69.6492, 18.9553,
        timezone: 'Europe/Oslo', date: tz.TZDateTime(loc, 2026, 6, 21, 12));
    expectSane('Tromso Jun 21', times, 'Europe/Oslo', 2026, 6, 21);
  });

  test('polar night: Tromsø midwinter stays on the requested day', () {
    // Sun does not rise at all; sunrise/maghrib/fajr/asr/isha are garbage,
    // only Dhuhr survives untouched.
    final loc = tz.getLocation('Europe/Oslo');
    final times = service.getTimes(69.6492, 18.9553,
        timezone: 'Europe/Oslo', date: tz.TZDateTime(loc, 2026, 12, 21, 12));
    expectSane('Tromso Dec 21', times, 'Europe/Oslo', 2026, 12, 21);
  });

  test('white night: London midsummer needs no polar repair', () {
    // Fajr at 18° is unreachable in June (clamped by the high-latitude
    // rule) but sunrise/sunset are real — the resolver must not fire.
    final loc = tz.getLocation('Europe/London');
    final times = service.getTimes(51.5074, -0.1278,
        timezone: 'Europe/London', date: tz.TZDateTime(loc, 2026, 6, 21, 12));
    expectSane('London Jun 21', times, 'Europe/London', 2026, 6, 21);
  });

  test('white night: Moscow midsummer stays on the requested day', () {
    final loc = tz.getLocation('Europe/Moscow');
    final times = service.getTimes(55.7558, 37.6173,
        timezone: 'Europe/Moscow', date: tz.TZDateTime(loc, 2026, 6, 21, 12));
    expectSane('Moscow Jun 21', times, 'Europe/Moscow', 2026, 6, 21);
  });
}
