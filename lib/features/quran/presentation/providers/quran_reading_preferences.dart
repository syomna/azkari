import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// وضع القراءة في صفحة المصحف.
///
/// لا علاقة له ببيانات المصحف نفسها (السور والآيات والصفحات): هذا تفضيل
/// **عرض** فقط، ولهذا هو provider مستقل عن [QuranProvider] (فصل الاهتمامات).
enum QuranReadingMode {
  /// الوضع كما كان دائماً: صفوف مزخرفة وحجم خطّ المصحف الافتراضي.
  traditional,

  /// وضع القراءة البسيط: بلا زخرفة، نصّ فقط بهوامش أوسع وحجم خطّ أكبر
  /// قليلاً (يُحترم ما اختاره المستخدم في [QuranReadingPreferences.fontSize]).
  simple,
}

/// تفضيلات قراءة المصحف: الوضع (تقليدي/بسيط) وحجم خطّ الآيات داخل القارئ.
///
/// مفاتيح التخزين مملوكة للprovider نفسه (بنمط [ThemeProvider]).
/// مقياس النصّ العام للتطبيق (0.8–1.5 من إعدادات تسهيلات الوصول) **يضرب**
/// فوق حجم هنا — المقياسان مستقلّان ويُحترمان معًا.
class QuranReadingPreferences extends ChangeNotifier {
  QuranReadingPreferences({required this.prefs}) {
    _mode = _readMode();
    _fontSize = _readFontSize();
  }

  final SharedPreferences prefs;

  static const String modeKey = 'quran_reading_mode_key';
  static const String fontSizeKey = 'quran_font_size_key';

  /// حدود حجم خطّ الآيات داخل القارئ، بـ`sp` مطلق (D4): الافتراضي 22،
  /// الخطوة 2، والنطاق 14–36.
  static const int minFontSize = 14;
  static const int maxFontSize = 36;
  static const int defaultFontSize = 22;
  static const int fontSizeStep = 2;

  QuranReadingMode _mode = QuranReadingMode.traditional;
  QuranReadingMode get mode => _mode;

  int _fontSize = defaultFontSize;

  /// حجم خطّ الآيات بالـ`sp` المطلق قبل ضرب مقياس النظام العام فوقه.
  int get fontSize => _fontSize;

  bool get isSimple => _mode == QuranReadingMode.simple;

  QuranReadingMode _readMode() {
    final stored = prefs.getString(modeKey);
    return switch (stored) {
      'simple' => QuranReadingMode.simple,
      // قيمة مجهولة أو غائبة = التقليدي (الوضع الافتراضي للمستخدم الحالي).
      _ => QuranReadingMode.traditional,
    };
  }

  int _readFontSize() {
    final stored = prefs.getInt(fontSizeKey) ?? defaultFontSize;
    return stored.clamp(minFontSize, maxFontSize);
  }

  Future<void> setMode(QuranReadingMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    await prefs.setString(modeKey, _mode.name);
    notifyListeners();
  }

  /// تبديل فوري بين الوضعين (يُستدعى من مفتاح شريط القارئ).
  Future<void> toggleMode() =>
      setMode(isSimple ? QuranReadingMode.traditional : QuranReadingMode.simple);

  /// تعيين حجم الخطّ؛ القيمة تُقصّ على [minFontSize]..[maxFontSize].
  Future<void> setFontSize(int size) async {
    final clamped = size.clamp(minFontSize, maxFontSize);
    if (_fontSize == clamped) return;
    _fontSize = clamped;
    await prefs.setInt(fontSizeKey, clamped);
    notifyListeners();
  }

  /// زرّ A+ داخل القارئ.
  Future<void> increaseFontSize() => setFontSize(_fontSize + fontSizeStep);

  /// زرّ A− داخل القارئ.
  Future<void> decreaseFontSize() => setFontSize(_fontSize - fontSizeStep);
}
