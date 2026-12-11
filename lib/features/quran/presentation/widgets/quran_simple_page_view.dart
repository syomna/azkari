import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart' as quran;

/// QCF basmallah ligatures: the exact four glyphs the traditional mode
/// renders for the basmallah, from the bundled QCF4_BSML font (four word
/// ligatures of the basmallah). Surahs 95 and 97 use a different final
/// glyph variant -- a font-mapping quirk mirrored from the package's own
/// BasmallahWidget.
const String _basmallahGlyphs = '\uFAD8\uFAD7\uFAD6\uFAD9';
const String _basmallahGlyphsVariant = '\uFAD8\uFAD7\uFAD6\uFAD5';

/// The QCF end-of-ayah rosette for [ayah] -- the ornate circle carrying
/// the verse number, exactly as traditional mode renders it (bundled
/// Hafs font). A few records (12:11, 41:47, 41:51) end with a stray NBSP
/// after their rosette, which makes `getayaNoQCF` return that NBSP; every
/// verse number has one identical glyph across the whole data set, so we
/// borrow the clean one from surah 2 (it contains all numbers 1..286).
String _rosetteGlyph(int surah, int ayah) {
  final String glyph = quran.getayaNoQCF(surah, ayah);
  final bool isQcfGlyph =
      glyph.length == 1 &&
      glyph.codeUnitAt(0) >= 0xE000 &&
      glyph.codeUnitAt(0) <= 0xF8FF;
  return isQcfGlyph ? glyph : quran.getayaNoQCF(2, ayah);
}

/// Simple reading mode of the mushaf: the same 604 printed pages (D1) as
/// flowing ayah text with an absolute font size the user picks from
/// [QuranReadingPreferences] (D4), dressed with the mushaf decorations
/// traditional mode uses -- cartouche surah banner, QCF end-of-ayah
/// rosettes, QCF basmallah -- so it reads like a mushaf while staying
/// size-adjustable.
///
/// Nothing here edits `getVerse()`/`aya_text` (D2): the words come from
/// the same source the traditional mode reads; only the verse-number
/// presentation is swapped for the canonical QCF glyph.
class QuranSimplePageView extends StatelessWidget {
  const QuranSimplePageView({
    super.key,
    required this.pageController,
    required this.fontSize,
    this.onPageChanged,
    this.onLongPressAyah,
    this.highlightedSurah,
    this.highlightedVerse,
    this.pageBackgroundColor,
  });

  /// The same PageController the traditional mode uses -- swapping modes
  /// remounts the PageView and rebuilds its position from `initialPage`,
  /// so the reader jumps back to the current page right after the frame
  /// (see plan section 3 of the simple-mode plan).
  final PageController pageController;

  /// Ayah font size in absolute sp, before the global system text scale
  /// multiplies on top of it.
  final double fontSize;

  /// Reports the page number (1..604) -- same contract as `QuranPageView`.
  final ValueChanged<int>? onPageChanged;

  /// Long-press on an ayah opens its tafseer (same as traditional mode).
  final void Function(int surah, int verse)? onLongPressAyah;

  final int? highlightedSurah;
  final int? highlightedVerse;

  final Color? pageBackgroundColor;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        color: pageBackgroundColor ?? Colors.transparent,
        child: PageView.builder(
          controller: pageController,
          physics: const BouncingScrollPhysics(),
          itemCount: 604,
          onPageChanged: (index) => onPageChanged?.call(index + 1),
          itemBuilder: (context, index) => _SimpleQuranPage(
            pageNumber: index + 1,
            fontSize: fontSize,
            onLongPressAyah: onLongPressAyah,
            highlightedSurah: highlightedSurah,
            highlightedVerse: highlightedVerse,
          ),
        ),
      ),
    );
  }
}

/// One page in simple mode: the page's ayahs as printed in the mushaf,
/// scrolled vertically when they exceed the screen height (large font).
class _SimpleQuranPage extends StatelessWidget {
  const _SimpleQuranPage({
    required this.pageNumber,
    required this.fontSize,
    this.onLongPressAyah,
    this.highlightedSurah,
    this.highlightedVerse,
  });

  final int pageNumber;
  final double fontSize;
  final void Function(int surah, int verse)? onLongPressAyah;
  final int? highlightedSurah;
  final int? highlightedVerse;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final List<Map<String, dynamic>> segments =
        quran.getPageData(pageNumber).cast<Map<String, dynamic>>();

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final segment in segments)
            ..._buildSegment(theme, segment),
        ],
      ),
    );
  }

  List<Widget> _buildSegment(
    ThemeData theme,
    Map<String, dynamic> segment,
  ) {
    final int surah = segment['surah'] as int;
    final int start = segment['start'] as int;
    final int end = segment['end'] as int;
    return [
      if (start == 1) ...[
        _SurahHeader(surahNumber: surah, fontSize: fontSize),
        // The basmallah is not an ayah in the other surahs; Al-Fatiha's
        // first ayah IS the basmallah and At-Tawbah has none at all.
        if (surah != 1 && surah != 9)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 6.h),
            child: Text(
              surah == 95 || surah == 97
                  ? _basmallahGlyphsVariant
                  : _basmallahGlyphs,
              textAlign: TextAlign.center,
              style: quran.QuranTextStyles.basmallahStyle(
                fontSize: fontSize,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
          ),
      ],
      for (int ayah = start; ayah <= end; ayah++)
        _AyahText(
          surah: surah,
          ayah: ayah,
          fontSize: fontSize,
          isHighlighted:
              highlightedSurah == surah && highlightedVerse == ayah,
          onLongPressAyah: onLongPressAyah,
        ),
    ];
  }
}

/// Mushaf surah cartouche: the decorative banner image the traditional
/// mode uses (same package asset), with the surah name centered inside
/// the empty panel. Long names shrink to fit the panel.
class _SurahHeader extends StatelessWidget {
  const _SurahHeader({required this.surahNumber, required this.fontSize});

  final int surahNumber;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    // The banner's center panel is transparent, so the page background
    // shows through it; the name must use the theme's body color to stay
    // readable in both light and dark mode (same as the package header).
    final Color nameColor =
        Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black;
    return Padding(
      padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Same proportion as the package's own header: the banner takes
          // 90% of the available width.
          final double headerWidth = constraints.maxWidth * 0.9;
          return Center(
            child: SizedBox(
              width: headerWidth,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Image(
                    image: const AssetImage(
                      'assets/surah_banner.png',
                      package: 'qcf_quran_lite',
                    ),
                    width: headerWidth,
                    fit: BoxFit.contain,
                  ),
                  // Keep the name inside the empty center panel (~40% of
                  // the banner) and scale it down when it is too long.
                  Positioned.fill(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: headerWidth * 0.30,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'سورة ${quran.getSurahNameArabic(surahNumber)}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppPalette.amiriFontFamily,
                              fontWeight: FontWeight.bold,
                              fontSize: fontSize * 1.1,
                              height: 1.2,
                              color: nameColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AyahText extends StatelessWidget {
  const _AyahText({
    required this.surah,
    required this.ayah,
    required this.fontSize,
    required this.isHighlighted,
    this.onLongPressAyah,
  });

  final int surah;
  final int ayah;
  final double fontSize;
  final bool isHighlighted;
  final void Function(int surah, int verse)? onLongPressAyah;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // `getVerse` returns `aya_text` including the end-of-verse number;
    // `trim` only drops the trailing whitespace/newline (D2).
    final String text = quran.getVerse(surah, ayah).trim();
    // Every canonical aya_text ends with its verse number as Arabic-Indic
    // digits. Keep the words byte-for-byte and swap only those digits for
    // the canonical QCF rosette traditional mode shows.
    final Match? verseNumber = RegExp(r'[٠-٩]+$').firstMatch(text);
    final TextStyle bodyStyle = TextStyle(
      fontFamily: AppPalette.amiriFontFamily,
      fontSize: fontSize,
      height: 1.9,
      color: theme.textTheme.bodyMedium?.color,
      // Same highlight color as traditional mode so the ayah whose
      // tafseer sheet is open stays visible.
      backgroundColor: isHighlighted
          ? AppPalette.mainColor.withValues(alpha: 0.4)
          : null,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: onLongPressAyah == null
          ? null
          : (_) {
              HapticFeedback.mediumImpact();
              onLongPressAyah!(surah, ayah);
            },
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 3.h),
        child: verseNumber == null
            ? Text(text, textAlign: TextAlign.justify, style: bodyStyle)
            : Text.rich(
                TextSpan(
                  children: [
                    // Everything up to the number; the NBSP separator is
                    // kept so the rosette can never start a new line.
                    TextSpan(text: text.substring(0, verseNumber.start)),
                    TextSpan(
                      text: _rosetteGlyph(surah, ayah),
                      style: quran.QuranTextStyles.hafsStyle(
                        fontSize: fontSize,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.justify,
                style: bodyStyle,
              ),
      ),
    );
  }
}
