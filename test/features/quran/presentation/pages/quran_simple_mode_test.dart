import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:azkar_app/core/utils/app_helpers.dart';
import 'package:azkar_app/features/quran/presentation/pages/quran_details_page.dart';
import 'package:azkar_app/features/quran/presentation/providers/quran_provider.dart';
import 'package:azkar_app/features/quran/presentation/providers/quran_reading_preferences.dart';
import 'package:azkar_app/features/quran/presentation/widgets/quran_simple_ayah_flow.dart';
import 'package:azkar_app/features/quran/presentation/widgets/quran_simple_page_view.dart';
import 'package:azkar_app/features/quran/presentation/widgets/tafseer_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart' as quran;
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

  testWidgets('simple mode shows mushaf banner and rosettes with controls',
      (tester) async {
    await _pumpReader(
      tester,
      initial: {QuranReadingPreferences.modeKey: 'simple'},
    );

    // The simple view is on screen, not the traditional line-based mushaf
    // page (whose FittedBox lines cannot be resized).
    expect(find.byType(QuranSimplePageView), findsOneWidget);
    expect(find.byType(quran.QuranPageView), findsNothing);
    // Mushaf cartouche banner instead of a plain surah title.
    expect(find.byType(Image), findsOneWidget);
    // All of the page's ayahs flow as ONE paragraph per segment instead
    // of one justified Text block per ayah.
    expect(find.byType(QuranSimpleAyahFlow), findsOneWidget);
    // Ayah numbers are QCF rosette glyphs rather than plain digits.
    expect(find.textContaining(RegExp(r'[\uE000-\uF8FF]')), findsWidgets);
    // Surah header (page 1 by default) and Al-Fatiha ayah texts at the
    // default size.
    expect(find.textContaining('الفاتحة'), findsWidgets);
    expect(_ayahWithFontSize(22), findsWidgets);
    // Font size buttons appear in simple mode only.
    expect(find.text('A+'), findsOneWidget);
    expect(find.text('A−'), findsOneWidget);
    // The bottom bar switch names both modes.
    expect(find.text('تقليدي'), findsOneWidget);
    expect(find.text('بسيط'), findsOneWidget);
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

    await tester.tap(find.text('بسيط'));
    await tester.pumpAndSettle();

    // Plan section 3 trap: a mode swap rebuilds the PageView from
    // `initialPage` (page 1) unless we jump after the frame -- so assert
    // the controller's actual position, not just the page pill, which can
    // stay stale.
    expect(pageView.controller!.page, 1.0);
    expect(find.text(_pillFor(2)), findsOneWidget);
    // And the swap really took effect: the simple view with its controls
    // and the QCF calligraphic basmallah are what's on screen now.
    expect(find.byType(QuranSimplePageView), findsOneWidget);
    expect(find.text('A+'), findsOneWidget);
    expect(find.textContaining('البقرة'), findsWidgets);
    expect(find.textContaining('\uFAD8\uFAD7\uFAD6\uFAD9'), findsOneWidget);

    // The switch takes us back too, and the reader still sits on page 2.
    await tester.tap(find.text('تقليدي'));
    await tester.pumpAndSettle();
    expect(pageView.controller!.page, 1.0);
    expect(find.text(_pillFor(2)), findsOneWidget);
    expect(find.byType(quran.QuranPageView), findsOneWidget);
    expect(find.byType(QuranSimplePageView), findsNothing);
    expect(find.text('A+'), findsNothing);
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

  testWidgets('long-press in simple mode opens the tafseer of the pressed ayah',
      (tester) async {
    await _pumpReader(
      tester,
      initial: {QuranReadingPreferences.modeKey: 'simple'},
    );

    // The paragraph starts (RTL) at its top-right corner with Al-Fatiha's
    // first ayah, so a press a little inside the first line must resolve
    // to 1:1 -- the hit test maps the touch point back through a
    // TextPainter laid out like the rendered text.
    final Rect flow = tester.getRect(_ayahWithFontSize(22));
    await tester.longPressAt(flow.topRight.translate(-24, 14));
    // No pumpAndSettle: the sheet shows a spinner while fetching the
    // tafseer and it never settles (same as the traditional-mode test).
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(TafseerSheet), findsOneWidget);
    // A wrong mapping would print a different surah:ayah in the title.
    expect(find.textContaining('تفسير الآية ١:١'), findsOneWidget);
  });
}
