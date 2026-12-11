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

  group('QuranReadingPreferences — mode', () {
    test('defaults to the traditional mode', () async {
      final prefs = await build();
      expect(prefs.mode, QuranReadingMode.traditional);
      expect(prefs.isSimple, isFalse);
    });

    test('defaults to traditional when nothing is stored', () async {
      final prefs = await build(initial: {'some_other_key': 'x'});
      expect(prefs.mode, QuranReadingMode.traditional);
    });

    test('unknown stored value is treated as traditional', () async {
      final prefs = await build(
        initial: {QuranReadingPreferences.modeKey: 'nonsense'},
      );
      expect(prefs.mode, QuranReadingMode.traditional);
    });

    test('setMode persists simple mode and it reloads after a new build',
        () async {
      final prefs = await build();
      await prefs.setMode(QuranReadingMode.simple);
      expect(prefs.mode, QuranReadingMode.simple);
      expect(prefs.isSimple, isTrue);

      // Restored from the same storage (fresh install / app restart).
      final restored = await build(
        initial: {QuranReadingPreferences.modeKey: 'simple'},
      );
      expect(restored.mode, QuranReadingMode.simple);
    });

    test('toggleMode switches between the modes and stores the result',
        () async {
      final prefs = await build();

      await prefs.toggleMode();
      expect(prefs.mode, QuranReadingMode.simple);
      expect(stored.getString(QuranReadingPreferences.modeKey), 'simple');

      await prefs.toggleMode();
      expect(prefs.mode, QuranReadingMode.traditional);
      expect(stored.getString(QuranReadingPreferences.modeKey), 'traditional');
    });

    test('setMode with the current value does not notify listeners', () async {
      final prefs = await build();
      var notifications = 0;
      prefs.addListener(() => notifications++);

      await prefs.setMode(QuranReadingMode.traditional);
      expect(notifications, 0);
    });
  });

  group('QuranReadingPreferences — fontSize', () {
    test('defaults to 22', () async {
      final prefs = await build();
      expect(prefs.fontSize, QuranReadingPreferences.defaultFontSize);
      expect(prefs.fontSize, 22);
    });

    test('stored value is restored as-is within bounds', () async {
      final prefs = await build(
        initial: {QuranReadingPreferences.fontSizeKey: 30},
      );
      expect(prefs.fontSize, 30);
    });

    test('value below the minimum clamps to 14', () async {
      final prefs = await build(
        initial: {QuranReadingPreferences.fontSizeKey: 1},
      );
      expect(prefs.fontSize, QuranReadingPreferences.minFontSize);
    });

    test('value above the maximum clamps to 36', () async {
      final prefs = await build(
        initial: {QuranReadingPreferences.fontSizeKey: 999},
      );
      expect(prefs.fontSize, QuranReadingPreferences.maxFontSize);
    });

    test('increase/decrease move by a step of 2 within the range', () async {
      final prefs = await build();

      await prefs.increaseFontSize();
      expect(prefs.fontSize, 24);

      await prefs.decreaseFontSize();
      await prefs.decreaseFontSize();
      expect(prefs.fontSize, 20);

      expect(stored.getInt(QuranReadingPreferences.fontSizeKey), 20);
    });

    test('bounds are honored when pressing the buttons repeatedly', () async {
      final prefs = await build(
        initial: {QuranReadingPreferences.fontSizeKey: 36},
      );

      await prefs.increaseFontSize();
      expect(prefs.fontSize, QuranReadingPreferences.maxFontSize);

      // Jump to the bottom first, then keep pressing.
      await prefs.setFontSize(14);
      await prefs.decreaseFontSize();
      expect(prefs.fontSize, QuranReadingPreferences.minFontSize);
    });

    test('setFontSize persists the value and it reloads', () async {
      final prefs = await build();
      await prefs.setFontSize(28);
      expect(prefs.fontSize, 28);
      expect(stored.getInt(QuranReadingPreferences.fontSizeKey), 28);

      final restored = await build(
        initial: {QuranReadingPreferences.fontSizeKey: 28},
      );
      expect(restored.fontSize, 28);
    });

    test('setFontSize outside the range clamps before saving', () async {
      final prefs = await build();
      await prefs.setFontSize(100);
      expect(prefs.fontSize, QuranReadingPreferences.maxFontSize);
      expect(stored.getInt(QuranReadingPreferences.fontSizeKey), 36);
    });

    test('setFontSize with the current value does not notify listeners',
        () async {
      final prefs = await build();
      var notifications = 0;
      prefs.addListener(() => notifications++);

      await prefs.setFontSize(QuranReadingPreferences.defaultFontSize);
      expect(notifications, 0);
    });
  });
}
