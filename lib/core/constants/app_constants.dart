class AppConstants {
  static const String morningAzkarCategory = 'أذكار الصباح';
  static const String eveningAzkarCategory = 'أذكار المساء';
  static const String favoriteCategory = 'المفضلة';
  static const String azkarCategory = 'الأذكار';
  static const String ad3yaCategory = 'الأدعية';
  static const String allAzkarCategory = 'جميع الأذكار';
  static const String holyQuran = 'القرآن الكريم';

  static const String shortSurahsTitle = 'سور قصيرة للصلاة';
  static const String surahs = 'السور الكريمة';

  /// عنوانا صفحتَي المكتبة. كان عنوان صفحة الأذكار "أذكار وأدعية" قبل فصل
  /// موضوعات الأدعية عنها، فصار لكل مكتبة عنوانها.
  static const String allAzkarPageTitle = 'مكتبة الأذكار';
  static const String ad3yaPageTitle = 'مكتبة الأدعية';
  static const String tasbeh = 'تسبيح';
  static const String mesbaha = 'المسبحة الإلكترونية';
  static const String namesOfAllah = 'أسماء الله الحسنى';
  static const String qibla = 'القبلة';

  // Links
  static const String playStoreURL =
      'https://play.google.com/store/apps/details?id=com.yomna.azkar_app';
  static const String appStoreURL =
      'https://apps.apple.com/eg/app/أذكــــاري-azkari/id6479560831';
}

/// Centralized [SharedPreferences] storage keys used across the app.
class PrefsKeys {
  PrefsKeys._();

  static const String favoriteCategories = 'fav_categories';
  static const String favoriteItems = 'fav_items';

  static const String latitude = 'lat';
  static const String longitude = 'lng';
  static const String cityName = 'city_name';
  static const String cityTimezone = 'city_timezone';
  static const String prayerTimeDate = 'prayer_time_date';
  static const String prayerCalcVersion = 'prayer_calc_version';

  /// 'hanafi' selects the Hanafi Asr shadow rule; anything else (or absent)
  /// keeps the historical Shafi default.
  static const String prayerMadhab = 'prayer_madhab';

  /// Calculation method chosen for automatic (GPS) location, stored as the
  /// [CalculationMethod] enum's name (e.g. 'ummAlQura'). Absent means the
  /// user left it on «حسب الموقع» and the coordinate resolver picks one.
  static const String prayerMethod = 'prayer_method';

  /// Prefix for stored (calculated) prayer times, e.g. "prayer_time_fajr".
  static const String prayerTimePrefix = 'prayer_time_';

  /// Prefix for manually overridden prayer times, e.g. "prayer_override_fajr".
  static const String prayerOverridePrefix = 'prayer_override_';

  /// Optional custom times (stored as "HH:mm") for morning/evening azkar.
  /// When unset, the app falls back to the prayer-derived default.
  static const String morningAzkarTime = 'azkar_morning_time';
  static const String eveningAzkarTime = 'azkar_evening_time';
}
