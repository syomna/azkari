import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart' as quran;

/// Basmallah header text: taken verbatim from the canonical `aya_text` of
/// 1:1 with only the trailing end-of-verse marker (`١`) removed. Quran text
/// is never edited by hand -- not a letter or a diacritic.
final String _basmallahText =
    quran.getVerse(1, 1).trim().replaceFirst(RegExp(r'\s+١$'), '');

/// Simple reading mode of the mushaf: the same 604 printed pages (D1) but
/// as plain ayah text -- no ornate line frames, no background art -- with
/// wider margins and an absolute font size the user picks from
/// [QuranReadingPreferences] (D4).
///
/// Nothing here changes `getVerse()`/`aya_text` (D2): the text comes from
/// the same source the traditional mode reads.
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
              _basmallahText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppPalette.amiriFontFamily,
                fontSize: fontSize,
                height: 1.9,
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

class _SurahHeader extends StatelessWidget {
  const _SurahHeader({required this.surahNumber, required this.fontSize});

  final int surahNumber;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
      child: Text(
        'سورة ${quran.getSurahNameArabic(surahNumber)}',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: AppPalette.amiriFontFamily,
          fontSize: fontSize * 1.25,
          fontWeight: FontWeight.bold,
          color: AppPalette.mainColor,
        ),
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
    // `getVerse` returns `aya_text` including the end-of-verse symbol;
    // `trim` only drops the trailing whitespace/newline (D2).
    final String text = quran.getVerse(surah, ayah).trim();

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
        child: Text(
          text,
          textAlign: TextAlign.justify,
          style: TextStyle(
            fontFamily: AppPalette.amiriFontFamily,
            fontSize: fontSize,
            height: 1.9,
            color: theme.textTheme.bodyMedium?.color,
            // Same highlight color as traditional mode so the ayah whose
            // tafseer sheet is open stays visible.
            backgroundColor: isHighlighted
                ? AppPalette.mainColor.withValues(alpha: 0.4)
                : null,
          ),
        ),
      ),
    );
  }
}
