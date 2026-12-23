import 'package:adhan_dart/adhan_dart.dart';
import 'package:azkar_app/core/constants/app_constants.dart';
import 'package:azkar_app/core/services/prayer_times_service.dart';
import 'package:azkar_app/features/azkar/presentation/providers/prayer_times_provider.dart';
import 'package:azkar_app/features/azkar/presentation/widgets/prayer_calculation_settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  // What the flutter_timezone plugin reports as the device timezone; without
  // this mock the provider's initial load waits on a platform channel that
  // never answers under the test binding.
  const tzChannel = MethodChannel('flutter_timezone');
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(tzChannel, (call) async {
      if (call.method == 'getLocalTimezone') return 'America/Los_Angeles';
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(tzChannel, null);
  });

  testWidgets('madhab and method choices persist through the provider',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      // Automatic location: no city, GPS coordinates, device timezone.
      PrefsKeys.latitude: 37.4219983,
      PrefsKeys.longitude: -122.084,
      PrefsKeys.cityTimezone: 'America/Los_Angeles',
    });
    final prefs = await SharedPreferences.getInstance();
    final provider = PrayerTimesProvider(
      prayerTimeService: PrayerTimeService(),
      sharedPreferences: prefs,
    );

    var reschedules = 0;
    await tester.pumpWidget(
      ChangeNotifierProvider<PrayerTimesProvider>.value(
        value: provider,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (context, child) => MaterialApp(
              debugShowCheckedModeBanner: false,
              home: Scaffold(
                body: PrayerCalculationSettings(
                  onChanged: () async {
                    reschedules++;
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // The constructor kicks off an unawaited load; pumping drains the
    // microtask-only work (stored coordinates, mocked platform channels).
    await tester.pump();
    expect(provider.prayerTimes, isNotNull,
        reason: 'constructor-triggered load never finished');

    // Both controls render with their defaults.
    expect(find.text('شافعي'), findsOneWidget);
    expect(find.text('تلقائي حسب الموقع'), findsOneWidget);

    // Pick the Hanafi Asr rule.
    await tester.tap(find.text('شافعي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حنفي'));
    await tester.pumpAndSettle();

    expect(provider.madhab, Madhab.hanafi);
    expect(reschedules, 1, reason: 'the page must reschedule notifications');

    // Pick an explicit calculation method for automatic location.
    await tester.tap(find.text('تلقائي حسب الموقع'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أم القرى'));
    await tester.pumpAndSettle();

    expect(provider.effectiveMethod, CalculationMethod.ummAlQura);
    expect(reschedules, 2);

    // Restoring «حسب الموقع» clears the stored choice. Flutter reopens the
    // menu scrolled to the selected item (it aligns it with the button), so
    // drag back up to reveal the first entry first.
    await tester.tap(find.text('أم القرى'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تلقائي حسب الموقع'));
    await tester.pumpAndSettle();

    expect(provider.effectiveMethod, isNull);
    expect(prefs.containsKey(PrefsKeys.prayerMethod), isFalse);
    expect(reschedules, 3);
  });
}
