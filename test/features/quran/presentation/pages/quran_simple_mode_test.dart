import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:azkar_app/core/utils/app_helpers.dart';
import 'package:azkar_app/features/quran/presentation/pages/quran_details_page.dart';
import 'package:azkar_app/features/quran/presentation/providers/quran_provider.dart';
import 'package:azkar_app/features/quran/presentation/providers/quran_reading_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/fake_just_audio_platform.dart';
import '../../../../helpers/quran_test_doubles.dart';

Widget _harness(QuranProvider provider, QuranReadingPreferences readingPrefs) {
  return ScreenUtilInit(
    designSize: const Size(430, 932),
    minTextAdapt: true,
    splitScreenMode: true,
    builder: (context, child) {
      ScreenUtil.init(context, designSize: const Size(430, 932));
      return ChangeNotifierProvider<QuranProvider>.value(
        value: provider,
        child: ChangeNotifierProvider<QuranReadingPreferences>.value(
          value: readingPrefs,
          child: const MaterialApp(home: QuranDetailPage()),
        ),
      );
    },
  );
}

/// Pumps the reader with a stored mode (traditional by default) and resets
/// the providers so every test starts from a clean page.
Future<void> _pumpReader(
  WidgetTester tester, {
  Map<String, Object> initial = const {},
}) async {
  SharedPreferences.setMockInitialValues(initial);
  final readingPrefs =
      QuranReadingPreferences(prefs: await SharedPreferences.getInstance());
  addTearDown(readingPrefs.dispose);
  final provider = buildTestQuranProvider();
  addTearDown(provider.dispose);
  await tester.pumpWidget(_harness(provider, readingPrefs));
  await tester.pumpAndSettle();
}

String _pillFor(int page) => '${AppHelpers.getArabicNumber(page)} / ٦٠٤';

/// An ayah text at an exact font size: we look at the widget's own style
/// because the system text scale is applied at paint time and never changes
/// the value stored in it.
Finder _ayahWithFontSize(double size) => find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          widget.style?.fontSize == size &&
          widget.style?.fontFamily == AppPalette.amiriFontFamily,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    JustAudioPlatform.instance = FakeJustAudioPlatform();
  });

  testWidgets('simple mode renders plain ayah text without line decoration',
      (tester) async {
    await _pumpReader(
      tester,
      initial: {QuranReadingPreferences.modeKey: 'simple'},
    );

    // No FittedBox = no ornate mushaf lines in simple mode.
    expect(find.byType(FittedBox), findsNothing);
    // Surah header (page 1 by default) and Al-Fatiha ayah texts at the
    // default size.
    expect(find.textContaining('الفاتحة'), findsWidgets);
    expect(_ayahWithFontSize(22), findsWidgets);
    // Font size buttons appear in simple mode only.
    expect(find.text('A+'), findsOneWidget);
    expect(find.text('A−'), findsOneWidget);
  });

  testWidgets('switching modes keeps the reader on the same page',
      (tester) async {
    await _pumpReader(tester);

    // Jump straight to page 2 -- the same thing a swipe does.
    final PageView pageView = tester.widget<PageView>(find.byType(PageView));
    pageView.controller!.jumpToPage(1);
    await tester.pumpAndSettle();
    expect(pageView.controller!.page, 1.0);
    expect(find.text(_pillFor(2)), findsOneWidget);

    await tester.tap(find.byTooltip('تبديل إلى الوضع البسيط'));
    await tester.pumpAndSettle();

    // Plan section 3 trap: a mode swap rebuilds the PageView from
    // `initialPage` (page 1) unless we jump after the frame -- so assert
    // the controller's actual position, not just the page pill, which can
    // stay stale.
    expect(pageView.controller!.page, 1.0);
    expect(find.text(_pillFor(2)), findsOneWidget);
    // And the swap really took effect: simple mode is what's on screen now.
    expect(find.byType(FittedBox), findsNothing);
    expect(find.textContaining('البقرة'), findsWidgets);
  });

  testWidgets('A+ and A− adjust the ayah font size live in simple mode',
      (tester) async {
    await _pumpReader(
      tester,
      initial: {QuranReadingPreferences.modeKey: 'simple'},
    );

    // Default is 22 (D4).
    expect(_ayahWithFontSize(22), findsWidgets);

    await tester.tap(find.text('A+'));
    await tester.pumpAndSettle();
    expect(_ayahWithFontSize(24), findsWidgets);
    expect(_ayahWithFontSize(22), findsNothing);

    await tester.tap(find.text('A+'));
    await tester.pumpAndSettle();
    expect(_ayahWithFontSize(26), findsWidgets);

    await tester.tap(find.text('A−'));
    await tester.pumpAndSettle();
    expect(_ayahWithFontSize(24), findsWidgets);
    expect(_ayahWithFontSize(26), findsNothing);
  });
}
