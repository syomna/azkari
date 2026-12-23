import 'package:adhan_dart/adhan_dart.dart';
import 'package:azkar_app/core/constants/app_cities.dart';
import 'package:azkar_app/core/constants/app_constants.dart';
import 'package:azkar_app/core/services/prayer_times_service.dart';
import 'package:azkar_app/features/azkar/presentation/providers/prayer_times_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  const tzChannel = MethodChannel('flutter_timezone');
  final service = PrayerTimeService();

  // What the flutter_timezone plugin reports as the device timezone.
  String deviceTimezone = 'America/Los_Angeles';

  setUp(() {
    deviceTimezone = 'America/Los_Angeles';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(tzChannel, (call) async {
      if (call.method == 'getLocalTimezone') return deviceTimezone;
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(tzChannel, null);
  });

  /// "Today" on the calendar that time zone is on right now — the same
  /// calendar [PrayerTimesProvider] stamps the stored times with, so the
  /// seeded `prayerTimeDate` always matches what the provider computes
  /// independently of which wall-clock date the test machine is on.
  String todayIn(String timezone) => tz.TZDateTime.now(tz.getLocation(timezone))
      .toIso8601String()
      .substring(0, 10);

  /// Emulates the emulator/phone that reported the bug: coordinates pinned by
  /// an earlier GPS fix, display timezone stored separately.
  const gpsLat = 37.4219983;
  const gpsLng = -122.084;

  DateTime fieldOf(PrayerTimes times, String key) => switch (key) {
        'fajr' => times.fajr,
        'sunrise' => times.sunrise,
        'dhuhr' => times.dhuhr,
        'asr' => times.asr,
        'maghrib' => times.maghrib,
        'isha' => times.isha,
        _ => throw ArgumentError(key),
      };

  /// The `H:mm` string [PrayerTimeService.calculateAndStore] would write for
  /// the given coordinates/timezone, recomputed independently of the provider.
  String expectedStored(double lat, double lng, String timezone, String key) {
    final times = service.getTimes(lat, lng, timezone: timezone);
    final wall = tz.TZDateTime.from(
        fieldOf(times, key).toUtc(), service.displayLocation(timezone));
    return '${wall.hour}:${wall.minute}';
  }

  /// The `H:mm` string for [key] recomputed with an explicit madhab and/or
  /// calculation method — what a settings change must have stored.
  String storedWith(String key,
      {double lat = gpsLat,
      double lng = gpsLng,
      String timezone = 'America/Los_Angeles',
      Madhab? madhab,
      CalculationMethod? method}) {
    final times = service.getTimes(lat, lng,
        timezone: timezone, madhab: madhab, method: method);
    final wall = tz.TZDateTime.from(
        fieldOf(times, key).toUtc(), service.displayLocation(timezone));
    return '${wall.hour}:${wall.minute}';
  }

  Future<PrayerTimesProvider> construct(
      Map<String, Object> initialValues) async {
    SharedPreferences.setMockInitialValues(initialValues);
    final prefs = await SharedPreferences.getInstance();
    final provider = PrayerTimesProvider(
      prayerTimeService: service,
      sharedPreferences: prefs,
    );
    // The constructor kicks off an unawaited load; wait for it to land.
    for (var i = 0; i < 100 && provider.prayerTimes == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(provider.prayerTimes, isNotNull,
        reason: 'constructor-triggered load never finished');
    return provider;
  }

  group('automatic location keeps the display timezone on the device one', () {
    test('a device timezone change recomputes today\'s stored times', () async {
      final provider = await construct({
        // GPS mode: no `city_name`, so the device is the reference.
        PrefsKeys.latitude: gpsLat,
        PrefsKeys.longitude: gpsLng,
        PrefsKeys.cityTimezone: 'America/Los_Angeles',
        PrefsKeys.prayerTimeDate: todayIn('America/Los_Angeles'),
      });
      final prefs = provider.sharedPreferences;

      expect(prefs.getString(PrefsKeys.cityTimezone), 'America/Los_Angeles');
      final before = prefs.getString('${PrefsKeys.prayerTimePrefix}dhuhr');
      expect(before,
          expectedStored(gpsLat, gpsLng, 'America/Los_Angeles', 'dhuhr'));

      // The system timezone moves (travel, DST, settings) while the day is
      // still today, so the stale-date check alone would never recompute.
      deviceTimezone = 'Africa/Cairo';

      final changed = await provider.refreshIfStale();

      expect(changed, isTrue,
          reason: 'a timezone change must be treated as a real change');
      expect(prefs.getString(PrefsKeys.cityTimezone), 'Africa/Cairo');
      final after = prefs.getString('${PrefsKeys.prayerTimePrefix}dhuhr');
      expect(after, expectedStored(gpsLat, gpsLng, 'Africa/Cairo', 'dhuhr'));
      expect(after, isNot(before),
          reason: 'times must move with the timezone, not stay stale');
      expect(
          prefs.getString(PrefsKeys.prayerTimeDate), todayIn('Africa/Cairo'));
    });

    test('unchanged timezone keeps the periodic recheck a no-op', () async {
      final provider = await construct({
        PrefsKeys.latitude: gpsLat,
        PrefsKeys.longitude: gpsLng,
        PrefsKeys.cityTimezone: 'America/Los_Angeles',
        PrefsKeys.prayerTimeDate: todayIn('America/Los_Angeles'),
      });
      final prefs = provider.sharedPreferences;
      final dhuhr = prefs.getString('${PrefsKeys.prayerTimePrefix}dhuhr');

      // The day-change timer calls this every minute; nothing moved.
      final changed = await provider.refreshIfStale();

      expect(changed, isFalse);
      expect(prefs.getString(PrefsKeys.cityTimezone), 'America/Los_Angeles');
      expect(prefs.getString('${PrefsKeys.prayerTimePrefix}dhuhr'), dhuhr);
    });

    test('a missing stored timezone is resolved from the device', () async {
      // Store written before the device timezone was ever resolved.
      final provider = await construct({
        PrefsKeys.latitude: gpsLat,
        PrefsKeys.longitude: gpsLng,
        PrefsKeys.prayerTimeDate: todayIn('America/Los_Angeles'),
      });
      final prefs = provider.sharedPreferences;

      expect(prefs.getString(PrefsKeys.cityTimezone), 'America/Los_Angeles');
      expect(prefs.getString('${PrefsKeys.prayerTimePrefix}dhuhr'),
          expectedStored(gpsLat, gpsLng, 'America/Los_Angeles', 'dhuhr'));
    });
  });

  group('a selected city keeps its own timezone', () {
    test('a device timezone change never touches the city\'s times', () async {
      final cairo = appCities.singleWhere((c) => c.name == 'القاهرة');
      final provider = await construct({
        PrefsKeys.cityName: cairo.name,
        PrefsKeys.cityTimezone: cairo.timezone,
        PrefsKeys.latitude: cairo.latitude,
        PrefsKeys.longitude: cairo.longitude,
        PrefsKeys.prayerTimeDate: todayIn(cairo.timezone),
      });
      final prefs = provider.sharedPreferences;

      expect(prefs.getString(PrefsKeys.cityTimezone), 'Africa/Cairo');
      expect(
          prefs.getString('${PrefsKeys.prayerTimePrefix}dhuhr'),
          expectedStored(
              cairo.latitude, cairo.longitude, cairo.timezone, 'dhuhr'));

      deviceTimezone = 'Asia/Tokyo';

      final changed = await provider.refreshIfStale();

      expect(changed, isFalse);
      expect(prefs.getString(PrefsKeys.cityTimezone), 'Africa/Cairo');
      expect(
          prefs.getString('${PrefsKeys.prayerTimePrefix}dhuhr'),
          expectedStored(
              cairo.latitude, cairo.longitude, cairo.timezone, 'dhuhr'));
    });
  });

  group('calculation-version and override hygiene', () {
    test('a calc-version bump recomputes stored times on the same day',
        () async {
      final provider = await construct({
        PrefsKeys.latitude: gpsLat,
        PrefsKeys.longitude: gpsLng,
        PrefsKeys.cityTimezone: 'America/Los_Angeles',
        PrefsKeys.prayerTimeDate: todayIn('America/Los_Angeles'),
      });
      final prefs = provider.sharedPreferences;
      // Simulate a store written by an older app version on today's date:
      // the day-stale check alone would happily keep these values.
      await prefs.setInt(
          PrefsKeys.prayerCalcVersion, PrayerTimeService.calcVersion - 1);
      await prefs.setString('${PrefsKeys.prayerTimePrefix}dhuhr', '23:59');

      final changed = await provider.refreshIfStale();

      expect(changed, isTrue,
          reason: 'a stale calc version must force a recompute');
      expect(prefs.getString('${PrefsKeys.prayerTimePrefix}dhuhr'),
          expectedStored(gpsLat, gpsLng, 'America/Los_Angeles', 'dhuhr'));
      expect(prefs.getInt(PrefsKeys.prayerCalcVersion),
          PrayerTimeService.calcVersion);
    });

    test('switching city clears manual prayer-time overrides', () async {
      final cairo = appCities.singleWhere((c) => c.name == 'القاهرة');
      final provider = await construct({
        PrefsKeys.cityName: cairo.name,
        PrefsKeys.cityTimezone: cairo.timezone,
        PrefsKeys.latitude: cairo.latitude,
        PrefsKeys.longitude: cairo.longitude,
        PrefsKeys.prayerTimeDate: todayIn(cairo.timezone),
      });

      // An override the user set for the previous location.
      provider.setOverride('asr', const TimeOfDay(hour: 16, minute: 30));
      expect(provider.isOverridden('asr'), isTrue);

      final riyadh = appCities.singleWhere((c) => c.name == 'الرياض');
      await provider.setCity(riyadh);

      expect(provider.isOverridden('asr'), isFalse,
          reason: 'an override belongs to the location it was set for');
      expect(provider.getDisplayTime('asr'),
          isNot(const TimeOfDay(hour: 16, minute: 30)),
          reason: 'the displayed Asr must be the new city\'s calculated one');
    });
  });

  group('calculation settings', () {
    test('setMadhab persists Hanafi and recomputes Asr only', () async {
      final provider = await construct({
        PrefsKeys.latitude: gpsLat,
        PrefsKeys.longitude: gpsLng,
        PrefsKeys.cityTimezone: 'America/Los_Angeles',
        PrefsKeys.prayerTimeDate: todayIn('America/Los_Angeles'),
      });
      final prefs = provider.sharedPreferences;
      String stored(String key) =>
          prefs.getString('${PrefsKeys.prayerTimePrefix}$key')!;
      final asrBefore = stored('asr');
      final dhuhrBefore = stored('dhuhr');

      expect(provider.madhab, Madhab.shafi);
      await provider.setMadhab(Madhab.hanafi);

      expect(prefs.getString(PrefsKeys.prayerMadhab), 'hanafi');
      expect(provider.madhab, Madhab.hanafi);
      // The Asr shadow rule is the only thing the madhab controls, and the
      // recompute must land immediately instead of at midnight.
      expect(stored('dhuhr'), dhuhrBefore);
      expect(stored('asr'), isNot(asrBefore));
      expect(stored('asr'), storedWith('asr', madhab: Madhab.hanafi));
    });

    test('setCalculationMethod stores the choice, recomputes, and restores auto',
        () async {
      final provider = await construct({
        PrefsKeys.latitude: gpsLat,
        PrefsKeys.longitude: gpsLng,
        PrefsKeys.cityTimezone: 'America/Los_Angeles',
        PrefsKeys.prayerTimeDate: todayIn('America/Los_Angeles'),
      });
      final prefs = provider.sharedPreferences;
      String stored(String key) =>
          prefs.getString('${PrefsKeys.prayerTimePrefix}$key')!;
      final ishaAuto = stored('isha');
      expect(provider.effectiveMethod, isNull,
          reason: 'the default is «حسب الموقع»');

      await provider.setCalculationMethod(CalculationMethod.ummAlQura);

      expect(prefs.getString(PrefsKeys.prayerMethod), 'ummAlQura');
      expect(provider.effectiveMethod, CalculationMethod.ummAlQura);
      expect(stored('isha'),
          storedWith('isha', method: CalculationMethod.ummAlQura));
      expect(stored('isha'), isNot(ishaAuto),
          reason: 'Umm al-Qura Isha (maghrib+90) differs from ISNA\'s angle');

      await provider.setCalculationMethod(null);

      expect(prefs.containsKey(PrefsKeys.prayerMethod), isFalse);
      expect(provider.effectiveMethod, isNull);
      expect(stored('isha'), ishaAuto,
          reason: 'clearing the choice falls back to the coordinate resolver');
    });

    test('a fixed city\'s method wins over the stored automatic choice',
        () async {
      final cairo = appCities.singleWhere((c) => c.name == 'القاهرة');
      final provider = await construct({
        PrefsKeys.cityName: cairo.name,
        PrefsKeys.cityTimezone: cairo.timezone,
        PrefsKeys.latitude: cairo.latitude,
        PrefsKeys.longitude: cairo.longitude,
        PrefsKeys.prayerTimeDate: todayIn(cairo.timezone),
        PrefsKeys.prayerMethod: 'ummAlQura',
      });
      final prefs = provider.sharedPreferences;

      expect(provider.effectiveMethod, cairo.method);
      expect(
          prefs.getString('${PrefsKeys.prayerTimePrefix}fajr'),
          storedWith('fajr',
              lat: cairo.latitude,
              lng: cairo.longitude,
              timezone: cairo.timezone,
              method: cairo.method),
          reason: 'the stored times must come from the city\'s method, '
              'not the ignored automatic-location choice');
    });
  });
}
