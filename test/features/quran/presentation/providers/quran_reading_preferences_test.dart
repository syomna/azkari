import 'package:azkar_app/features/quran/presentation/providers/quran_reading_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences stored;

  Future<QuranReadingPreferences> build({
    Map<String, Object> initial = const {},
  }) async {
    SharedPreferences.setMockInitialValues(initial);
    stored = await SharedPreferences.getInstance();
    final prefs = QuranReadingPreferences(prefs: stored);
    addTearDown(prefs.dispose);
    return prefs;
  }

  group('QuranReadingPreferences — الوضع (mode)', () {
    test('الافتراضي هو الوضع التقليدي', () async {
      final prefs = await build();
      expect(prefs.mode, QuranReadingMode.traditional);
      expect(prefs.isSimple, isFalse);
    });

    test('الافتراضي محفوظ عند عدم وجود قيمة مخزّنة', () async {
      final prefs = await build(initial: {'some_other_key': 'x'});
      expect(prefs.mode, QuranReadingMode.traditional);
    });

    test('قيمة مجهولة في التخزين تعامل كالتقليدي', () async {
      final prefs = await build(
        initial: {QuranReadingPreferences.modeKey: 'nonsense'},
      );
      expect(prefs.mode, QuranReadingMode.traditional);
    });

    test('setMode يحفظ الوضع البسيط ويُعاد تحميله بعد الإنشاء من جديد',
        () async {
      final prefs = await build();
      await prefs.setMode(QuranReadingMode.simple);
      expect(prefs.mode, QuranReadingMode.simple);
      expect(prefs.isSimple, isTrue);

      // استعادة من نفس التخزين (مستخدم جديد / إعادة تشغيل).
      final restored = await build(
        initial: {QuranReadingPreferences.modeKey: 'simple'},
      );
      expect(restored.mode, QuranReadingMode.simple);
    });

    test('toggleMode يبدّل بين الوضعين فورًا ويخزّن النتيجة', () async {
      final prefs = await build();

      await prefs.toggleMode();
      expect(prefs.mode, QuranReadingMode.simple);
      expect(stored.getString(QuranReadingPreferences.modeKey), 'simple');

      await prefs.toggleMode();
      expect(prefs.mode, QuranReadingMode.traditional);
      expect(stored.getString(QuranReadingPreferences.modeKey), 'traditional');
    });

    test('setMode بالقيمة الحالية لا يُخطر المستمعين', () async {
      final prefs = await build();
      var notifications = 0;
      prefs.addListener(() => notifications++);

      await prefs.setMode(QuranReadingMode.traditional);
      expect(notifications, 0);
    });
  });

  group('QuranReadingPreferences — حجم الخط (fontSize)', () {
    test('الافتراضي 22', () async {
      final prefs = await build();
      expect(prefs.fontSize, QuranReadingPreferences.defaultFontSize);
      expect(prefs.fontSize, 22);
    });

    test('القيمة المخزّنة تُعاد مع تطبيق الحدود', () async {
      final prefs = await build(
        initial: {QuranReadingPreferences.fontSizeKey: 30},
      );
      expect(prefs.fontSize, 30);
    });

    test('قيمة أقل من الحد الأدنى تُقصّ إلى 14', () async {
      final prefs = await build(
        initial: {QuranReadingPreferences.fontSizeKey: 1},
      );
      expect(prefs.fontSize, QuranReadingPreferences.minFontSize);
    });

    test('قيمة أعلى من الحد الأقصى تُقصّ إلى 36', () async {
      final prefs = await build(
        initial: {QuranReadingPreferences.fontSizeKey: 999},
      );
      expect(prefs.fontSize, QuranReadingPreferences.maxFontSize);
    });

    test('increase/decrease يتحرّكان بخطوة 2 داخل النطاق', () async {
      final prefs = await build();

      await prefs.increaseFontSize();
      expect(prefs.fontSize, 24);

      await prefs.decreaseFontSize();
      await prefs.decreaseFontSize();
      expect(prefs.fontSize, 20);

      expect(stored.getInt(QuranReadingPreferences.fontSizeKey), 20);
    });

    test('الحدود تُحترم عند الضغط المتكرر على الزرّين', () async {
      final prefs = await build(
        initial: {QuranReadingPreferences.fontSizeKey: 36},
      );

      await prefs.increaseFontSize();
      expect(prefs.fontSize, QuranReadingPreferences.maxFontSize);

      // أقصى انتقال للأسفل ثم الضغط أكثر.
      await prefs.setFontSize(14);
      await prefs.decreaseFontSize();
      expect(prefs.fontSize, QuranReadingPreferences.minFontSize);
    });

    test('setFontSize يحفظ القيمة ويُعاد تحميلها', () async {
      final prefs = await build();
      await prefs.setFontSize(28);
      expect(prefs.fontSize, 28);
      expect(stored.getInt(QuranReadingPreferences.fontSizeKey), 28);

      final restored = await build(
        initial: {QuranReadingPreferences.fontSizeKey: 28},
      );
      expect(restored.fontSize, 28);
    });

    test('setFontSize خارج النطاق يُقصّ قبل الحفظ', () async {
      final prefs = await build();
      await prefs.setFontSize(100);
      expect(prefs.fontSize, QuranReadingPreferences.maxFontSize);
      expect(stored.getInt(QuranReadingPreferences.fontSizeKey), 36);
    });

    test('setFontSize بالقيمة الحالية لا يُخطر المستمعين', () async {
      final prefs = await build();
      var notifications = 0;
      prefs.addListener(() => notifications++);

      await prefs.setFontSize(QuranReadingPreferences.defaultFontSize);
      expect(notifications, 0);
    });
  });
}
