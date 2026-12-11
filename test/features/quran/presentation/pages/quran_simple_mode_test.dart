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

/// يضخّ القراءة بوضع مخزَّن مسبق (افتراضياً التقليدي) ويعيد ضبط مزوّدات
/// كل اختبار ليبدأ من صفحةٍ نظيفة.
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

/// نصّ آية بحجم خطّ بعينه: نبحث في `style` الودجت نفسه لأن مقياس النظام
/// يُطبَّق وقت الرسم ولا يغيّر القيمة المخزَّنة فيه.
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

    // لا FittedBox = لا سطور المصحف المزخرفة في الوضع البسيط.
    expect(find.byType(FittedBox), findsNothing);
    // رأس السورة (الصفحة 1 افتراضياً) ونصوص آيات الفاتحة بحجمها الافتراضي.
    expect(find.textContaining('الفاتحة'), findsWidgets);
    expect(_ayahWithFontSize(22), findsWidgets);
    // أزرار حجم الخط تظهر في الوضع البسيط وحده.
    expect(find.text('A+'), findsOneWidget);
    expect(find.text('A−'), findsOneWidget);
  });

  testWidgets('switching modes keeps the reader on the same page',
      (tester) async {
    await _pumpReader(tester);

    // انتقال لصفحة 2 قفزةً مباشرة — نفس ما يفعله المستخدم بالتمرير.
    final PageView pageView = tester.widget<PageView>(find.byType(PageView));
    pageView.controller!.jumpToPage(1);
    await tester.pumpAndSettle();
    expect(pageView.controller!.page, 1.0);
    expect(find.text(_pillFor(2)), findsOneWidget);

    await tester.tap(find.byTooltip('تبديل إلى الوضع البسيط'));
    await tester.pumpAndSettle();

    // المصيدة §3: تبديل الوضع يُعيد بناء الـPageView من `initialPage`
    // (صفحة الفتح 1) لولا القفز ما بعد الإطار — فنتحقق من الموضع الفعلي
    // للـcontroller لا من شريط الصفحة وحده لأنه قد يبقى قديماً.
    expect(pageView.controller!.page, 1.0);
    expect(find.text(_pillFor(2)), findsOneWidget);
    // والتبديل فعّال فعلاً: الوضع البسيط هو المعروض الآن.
    expect(find.byType(FittedBox), findsNothing);
    expect(find.textContaining('البقرة'), findsWidgets);
  });

  testWidgets('A+ and A− adjust the ayah font size live in simple mode',
      (tester) async {
    await _pumpReader(
      tester,
      initial: {QuranReadingPreferences.modeKey: 'simple'},
    );

    // الافتراضي 22 (D4).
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
