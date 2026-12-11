import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reading mode of the mushaf page.
///
/// Unrelated to the mushaf data itself (surahs, ayahs, pages): this is a
/// pure *display* preference, which is why it lives in its own provider
/// instead of [QuranProvider] (separation of concerns, D3).
enum QuranReadingMode {
  /// How it always was: ornate mushaf frames and the default mushaf font
  /// size.
  traditional,

  /// Plain reading: no decoration, text only with wider margins and a
  /// slightly larger font size (honors what the user picks in
  /// [QuranReadingPreferences.fontSize]).
  simple,
}

/// Mushaf reading preferences: mode (traditional/simple) and ayah font
/// size inside the reader.
///
/// Storage keys are owned by the provider itself ([ThemeProvider] pattern).
/// The app-wide text scale (0.8-1.5 from accessibility settings)
/// *multiplies* on top of the size here -- the two scales are independent
/// and both are honored (D4).
class QuranReadingPreferences extends ChangeNotifier {
  QuranReadingPreferences({required this.prefs}) {
    _mode = _readMode();
    _fontSize = _readFontSize();
  }

  final SharedPreferences prefs;

  static const String modeKey = 'quran_reading_mode_key';
  static const String fontSizeKey = 'quran_font_size_key';

  /// Bounds of the ayah font size inside the reader, in absolute `sp`
  /// (D4): default 22, step 2, range 14-36.
  static const int minFontSize = 14;
  static const int maxFontSize = 36;
  static const int defaultFontSize = 22;
  static const int fontSizeStep = 2;

  QuranReadingMode _mode = QuranReadingMode.traditional;
  QuranReadingMode get mode => _mode;

  int _fontSize = defaultFontSize;

  /// Ayah font size in absolute `sp` before the global system text scale
  /// multiplies on top of it.
  int get fontSize => _fontSize;

  bool get isSimple => _mode == QuranReadingMode.simple;

  QuranReadingMode _readMode() {
    final stored = prefs.getString(modeKey);
    return switch (stored) {
      'simple' => QuranReadingMode.simple,
      // Unknown or missing value = traditional (the default mode of
      // current users).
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

  /// Instant swap between the two modes (wired to the reader bottom bar).
  Future<void> toggleMode() =>
      setMode(isSimple ? QuranReadingMode.traditional : QuranReadingMode.simple);

  /// Sets the font size; the value is clamped to
  /// [minFontSize]..[maxFontSize].
  Future<void> setFontSize(int size) async {
    final clamped = size.clamp(minFontSize, maxFontSize);
    if (_fontSize == clamped) return;
    _fontSize = clamped;
    await prefs.setInt(fontSizeKey, clamped);
    notifyListeners();
  }

  /// The A+ button inside the reader.
  Future<void> increaseFontSize() => setFontSize(_fontSize + fontSizeStep);

  /// The A- button inside the reader.
  Future<void> decreaseFontSize() => setFontSize(_fontSize - fontSizeStep);
}
