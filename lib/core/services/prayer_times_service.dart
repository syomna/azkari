import 'package:adhan_dart/adhan_dart.dart';
import 'package:azkar_app/core/constants/app_constants.dart';
import 'package:azkar_app/core/services/calculation_method_resolver.dart';
import 'package:azkar_app/core/services/polar_times_resolver.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class PrayerTimeService {
  static final PrayerTimeService _prayerTimeService =
      PrayerTimeService._internal();
  factory PrayerTimeService() => _prayerTimeService;
  PrayerTimeService._internal();

  /// Version of the calculation logic behind the stored times.
  /// [calculateAndStore] stamps it; bump whenever the method mapping, madhab,
  /// tz data or polar handling changes so older stored values are treated as
  /// stale and recomputed instead of surviving until the next calendar day.
  static const int calcVersion = 2;

  static const _timePrefix = PrefsKeys.prayerTimePrefix;
  static const _overridePrefix = PrefsKeys.prayerOverridePrefix;
  static const prayerKeys = [
    'fajr',
    'sunrise',
    'dhuhr',
    'asr',
    'maghrib',
    'isha'
  ];

  Future<Position?>? _ongoingLocationFetch;

  Future<Position?> getCurrentLocation() async {
    return _ongoingLocationFetch ??= _fetchLocation();
  }

  Future<Position?> _fetchLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await Geolocator.openLocationSettings();
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        try {
          permission = await Geolocator.requestPermission();
        } catch (e) {
          return null;
        }
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 30),
        ),
      );
    } catch (e) {
      return null;
    } finally {
      _ongoingLocationFetch = null;
    }
  }

  /// [madhab] selects the Asr shadow rule: [Madhab.shafi] (default, the
  /// historical behavior) or [Madhab.hanafi] (later Asr).
  PrayerTimes getTimes(double lat, double lng,
      {CalculationMethod? method,
      String? timezone,
      tz.TZDateTime? date,
      Madhab? madhab}) {
    final coordinates = Coordinates(lat, lng);
    final params = paramsForMethod(method ?? methodForCoordinates(lat, lng));
    params.madhab = madhab ?? Madhab.shafi;
    // Above ~48° the twilight angle is often never reached (white nights);
    // adhan recommends the seventh-of-the-night rule there instead of the
    // default middle-of-the-night clamp.
    params.highLatitudeRule = HighLatitudeRule.recommended(coordinates);
    // The calculation day must be "today" in the target display timezone so
    // prayer times (especially dawn/dusk) resolve to the correct calendar day.
    // adhan_dart returns UTC DateTimes; consumers convert via [_displayLocation].
    final location = _displayLocation(timezone);
    final today = date ?? tz.TZDateTime.now(location);
    final times = PrayerTimes(
      coordinates: coordinates,
      date: today,
      calculationParameters: params,
      precision: false,
    );
    // Polar day/night makes adhan_dart return instants weeks off the
    // requested day; [resolvePolarTimes] borrows a usable nearby day.
    resolvePolarTimes(times, location, today);
    return times;
  }

  /// The [tz.Location] prayer times are displayed in; exposed for callers that
  /// build calendar dates themselves (e.g. the widget's multi-day snapshot).
  tz.Location displayLocation(String? timezone) => _displayLocation(timezone);

  /// Wall-clock times, in the display timezone, for the given calendar [date].
  /// Used to precompute the widget's rolling multi-day data without relying on
  /// today's stored values.
  Map<String, DateTime> dailyTimes(double lat, double lng, tz.TZDateTime date,
      {CalculationMethod? method, String? timezone, Madhab? madhab}) {
    final times = getTimes(lat, lng,
        method: method, timezone: timezone, date: date, madhab: madhab);
    return _prayerTimesToMap(times, timezone);
  }

  /// The madhab stored in [prefs] (default Shafi), ready to hand to
  /// [getTimes]/[dailyTimes] so every consumer agrees on the Asr rule.
  static Madhab madhabFromPrefs(SharedPreferences prefs) =>
      prefs.getString(PrefsKeys.prayerMadhab) == 'hanafi'
          ? Madhab.hanafi
          : Madhab.shafi;

  /// The automatic-location calculation method stored in [prefs], or `null`
  /// when the user left it on «حسب الموقع» — callers then pass `null` through
  /// so [methodForCoordinates] decides. A fixed city's own method is not read
  /// here; it wins at the call site.
  static CalculationMethod? methodFromPrefs(SharedPreferences prefs) {
    final raw = prefs.getString(PrefsKeys.prayerMethod);
    if (raw == null) return null;
    for (final m in CalculationMethod.values) {
      if (m.name == raw) return m;
    }
    return null;
  }

  static bool _tzInitialized = false;

  void _ensureTzData() {
    if (!_tzInitialized) {
      tzdata.initializeTimeZones();
      _tzInitialized = true;
    }
  }

  /// The device's IANA timezone name (e.g. "Africa/Cairo"), or `null` if it
  /// can't be resolved. Auto-location prayer times must be computed in this
  /// timezone explicitly — relying on the global `tz.local` is unsafe because
  /// it is still UTC at cold start until something else sets it.
  Future<String?> getDeviceTimezone() async {
    try {
      return (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (e) {
      return null;
    }
  }

  /// The [tz.Location] prayer times are displayed in: the fixed city's IANA
  /// timezone when given, otherwise the device timezone. Falls back to the
  /// device timezone when the city timezone is not present in the bundled
  /// `timezone` data.
  tz.Location _displayLocation(String? timezone) {
    _ensureTzData();
    if (timezone != null) {
      try {
        return tz.getLocation(timezone);
      } catch (_) {
        // Not in the bundled DB subset -> fall through to device timezone.
      }
    }
    return tz.local;
  }

  /// Calculate from package and persist calculated times to prefs.
  /// Call once on app start or when location changes.
  Future<void> calculateAndStore(
      double lat, double lng, SharedPreferences prefs,
      {CalculationMethod? method, String? timezone}) async {
    final times = getTimes(lat, lng,
        method: method,
        timezone: timezone,
        madhab: madhabFromPrefs(prefs));
    final map = _prayerTimesToMap(times, timezone);
    for (final key in prayerKeys) {
      final dt = map[key]!;
      prefs.setString('$_timePrefix$key', '${dt.hour}:${dt.minute}');
    }
    // Provenance: these times came from the current calculation logic; a
    // later [calcVersion] bump marks them stale and forces a recompute.
    await prefs.setInt(PrefsKeys.prayerCalcVersion, calcVersion);
  }

  /// Converts adhan_dart's UTC results into the display timezone's wall clock,
  /// keeping stored times (and thus every downstream consumer) city-local.
  Map<String, DateTime> _prayerTimesToMap(PrayerTimes times, String? timezone) {
    final loc = _displayLocation(timezone);
    DateTime inDisplayTz(DateTime utc) => tz.TZDateTime.from(utc.toUtc(), loc);
    return {
      'fajr': inDisplayTz(times.fajr),
      'sunrise': inDisplayTz(times.sunrise),
      'dhuhr': inDisplayTz(times.dhuhr),
      'asr': inDisplayTz(times.asr),
      'maghrib': inDisplayTz(times.maghrib),
      'isha': inDisplayTz(times.isha),
    };
  }

  /// Returns the effective TimeOfDay for each prayer.
  /// Override wins over calculated; falls back to calculated if no override.
  Map<String, TimeOfDay> getEffectiveTimes(SharedPreferences prefs) {
    final result = <String, TimeOfDay>{};
    for (final key in prayerKeys) {
      final raw = prefs.getString('$_overridePrefix$key') ??
          prefs.getString('$_timePrefix$key');
      if (raw != null) {
        final parsed = _parseTimeOfDay(raw);
        if (parsed != null) {
          result[key] = parsed;
        }
      }
    }
    return result;
  }

  /// Parses a stored "h:mm" override. Out-of-range (e.g. corrupted/legacy
  /// "25:99") or unparsable values return null so we never feed a bogus
  /// TimeOfDay into the prayer rows or notification scheduler.
  TimeOfDay? _parseTimeOfDay(String raw) {
    try {
      final parts = raw.split(':');
      final hour = int.parse(parts[0]);
      final minute = parts.length > 1 ? int.parse(parts[1]) : 0;
      if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
      return TimeOfDay(hour: hour, minute: minute);
    } catch (_) {
      return null;
    }
  }

  void saveOverride(String key, TimeOfDay time, SharedPreferences prefs) {
    prefs.setString('$_overridePrefix$key', '${time.hour}:${time.minute}');
  }

  void clearOverride(String key, SharedPreferences prefs) {
    prefs.remove('$_overridePrefix$key');
  }

  void clearAllOverrides(SharedPreferences prefs) {
    for (final key in prayerKeys) {
      prefs.remove('$_overridePrefix$key');
    }
  }

  bool hasOverride(String key, SharedPreferences prefs) {
    return prefs.containsKey('$_overridePrefix$key');
  }
}
