import 'package:adhan_dart/adhan_dart.dart';
import 'package:azkar_app/core/constants/app_constants.dart';
import 'package:azkar_app/core/services/prayer_times_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  final service = PrayerTimeService();

  test('Hanafi madhab computes a later Asr than Shafi', () {
    final loc = tz.getLocation('Asia/Karachi');
    final date = tz.TZDateTime(loc, 2026, 6, 15, 12);
    final shafi = service.getTimes(24.8607, 67.0011,
        timezone: 'Asia/Karachi', date: date, madhab: Madhab.shafi);
    final hanafi = service.getTimes(24.8607, 67.0011,
        timezone: 'Asia/Karachi', date: date, madhab: Madhab.hanafi);

    expect(hanafi.asr.isAfter(shafi.asr), isTrue,
        reason: 'Hanafi shadow factor2 must put Asr later');
    // The Asr shadow rule is the only thing the madhab controls.
    expect(hanafi.fajr, shafi.fajr);
    expect(hanafi.sunrise, shafi.sunrise);
    expect(hanafi.dhuhr, shafi.dhuhr);
    expect(hanafi.maghrib, shafi.maghrib);
    expect(hanafi.isha, shafi.isha);
  });

  test('madhabFromPrefs defaults to Shafi and honors "hanafi"', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(PrayerTimeService.madhabFromPrefs(prefs), Madhab.shafi);

    await prefs.setString(PrefsKeys.prayerMadhab, 'shafi');
    expect(PrayerTimeService.madhabFromPrefs(prefs), Madhab.shafi);

    await prefs.setString(PrefsKeys.prayerMadhab, 'hanafi');
    expect(PrayerTimeService.madhabFromPrefs(prefs), Madhab.hanafi);
  });
}
