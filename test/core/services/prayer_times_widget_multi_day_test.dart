import 'dart:convert';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:azkar_app/core/services/prayer_times_service.dart';
import 'package:azkar_app/core/services/prayer_times_widget_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  test('buildMultiDayTimes produces 14 sequential, fully populated days',
      () async {
    SharedPreferences.setMockInitialValues({
      'lat': 30.0444,
      'lng': 31.2357,
      'city_name': 'القاهرة',
      'city_timezone': 'Africa/Cairo',
    });
    final prefs = await SharedPreferences.getInstance();

    final map = PrayerTimesWidgetService.buildMultiDayTimes(prefs: prefs);

    expect(map.length, PrayerTimesWidgetService.widgetDays);
    final keys = map.keys.toList();
    final first = DateTime.parse(keys.first);
    for (var i = 0; i < keys.length; i++) {
      final d = DateTime.parse(keys[i]);
      expect(d.difference(first).inDays, i, reason: 'days must be sequential');
      final day = map[keys[i]]!;
      for (final prayer in [
        'fajr',
        'sunrise',
        'dhuhr',
        'asr',
        'maghrib',
        'isha'
      ]) {
        final raw = day[prayer]!;
        expect(
          RegExp(r'^\d{1,2}:\d{2} (ص|م)$').hasMatch(raw),
          isTrue,
          reason: '$prayer = "$raw" should be a 12-hour Arabic time',
        );
      }
      expect(day['hijri'], isNotEmpty);
      expect(day['gregorian'], isNotEmpty);
    }

    // Snapshot must round-trip through JSON (that is how the widget reads it).
    expect(jsonDecode(jsonEncode(map)), map);
  });

  test('manual override wins over the calculated time in every snapshot day',
      () async {
    SharedPreferences.setMockInitialValues({
      'lat': 30.0444,
      'lng': 31.2357,
      'city_name': 'القاهرة',
      'prayer_override_fajr': '3:00',
    });
    final prefs = await SharedPreferences.getInstance();

    final map = PrayerTimesWidgetService.buildMultiDayTimes(prefs: prefs);

    for (final day in map.values) {
      expect(day['fajr'], '3:00 ص');
    }
  });

  test('returns empty map when no location is available', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    expect(PrayerTimesWidgetService.buildMultiDayTimes(prefs: prefs), isEmpty);
  });

  test('the stored automatic-location method drives the snapshot times',
      () async {
    SharedPreferences.setMockInitialValues({
      'lat': 30.0444,
      'lng': 31.2357,
      // No city: automatic location, so the stored choice applies. The
      // coordinate resolver would pick Egyptian (19.5°); Umm al-Qura uses
      // 18.5°, so Fajr separates the two unambiguously.
      'city_timezone': 'Africa/Cairo',
      'prayer_method': 'ummAlQura',
    });
    final prefs = await SharedPreferences.getInstance();

    final map = PrayerTimesWidgetService.buildMultiDayTimes(prefs: prefs);
    final firstKey = map.keys.first;
    final day = DateTime.parse(firstKey);
    final loc = tz.getLocation('Africa/Cairo');
    final date = tz.TZDateTime(loc, day.year, day.month, day.day);

    final service = PrayerTimeService();
    final chosen = service.dailyTimes(30.0444, 31.2357, date,
        timezone: 'Africa/Cairo', method: CalculationMethod.ummAlQura);
    final resolved = service.dailyTimes(30.0444, 31.2357, date,
        timezone: 'Africa/Cairo');

    final storedFajr = map[firstKey]!['fajr']!;
    // The snapshot stores 12-hour Arabic times; read the minutes back.
    int minutesOf(String arabic12) {
      final m = RegExp(r'^(\d{1,2}):(\d{2}) (ص|م)$').firstMatch(arabic12)!;
      var hour = int.parse(m.group(1)!);
      if (m.group(3) == 'م' && hour != 12) hour += 12;
      if (m.group(3) == 'ص' && hour == 12) hour = 0;
      return hour * 60 + int.parse(m.group(2)!);
    }

    expect(minutesOf(storedFajr),
        chosen['fajr']!.hour * 60 + chosen['fajr']!.minute,
        reason: 'the widget must use the stored method, not the resolver');
    expect(minutesOf(storedFajr),
        isNot(resolved['fajr']!.hour * 60 + resolved['fajr']!.minute),
        reason: 'Umm al-Qura and the coordinate resolver must disagree here');
  });
}
