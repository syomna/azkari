import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart' as quran;

/// Trailing Arabic-Indic digits of `aya_text`: every canonical verse ends
/// with its own number as digits (after whitespace), which we swap for
/// the QCF rosette.
final RegExp _verseNumberPattern = RegExp(r'[٠-٩]+$');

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

/// A source line break inside `aya_text` only separates words; kept as-is
/// it would tear a ragged forced break out of the flowing paragraph, so it
/// becomes a space. No letter or diacritic is touched (D2).
String _flowingText(String text) => text.replaceAll(RegExp(r'\r?\n+'), ' ');

/// Where one ayah's text sits inside the combined paragraph, as UTF-16
/// code-unit offsets (the same unit [TextPosition.offset] reports).
class _AyahRange {
  const _AyahRange(this.start, this.end, this.surah, this.ayah);

  final int start;
  final int end;
  final int surah;
  final int ayah;
}

/// The ayahs of one segment of a simple-mode page as a SINGLE flowing
/// paragraph: ayahs follow each other on the same line, each closed by its
/// QCF rosette -- the way a printed mushaf reads -- instead of one
/// justified block per ayah.
///
/// Flutter has no per-span gesture, so a long-press maps its touch point
/// back to the ayah under the finger through a [TextPainter] laid out with
/// the same span, text scale and width as the rendered [Text].
///
/// Nothing here edits `getVerse()`/`aya_text` (D2): the words come from
/// the same source the traditional mode reads; only the verse-number
/// presentation is swapped for the canonical QCF glyph.
class QuranSimpleAyahFlow extends StatelessWidget {
  const QuranSimpleAyahFlow({
    super.key,
    required this.surah,
    required this.start,
    required this.end,
    required this.fontSize,
    this.onLongPressAyah,
    this.highlightedSurah,
    this.highlightedVerse,
  });

  /// Surah every ayah in [start]..[end] belongs to.
  final int surah;

  /// First and last ayah of the segment (inclusive).
  final int start;
  final int end;

  /// Ayah font size in absolute sp, before the system text scale.
  final double fontSize;

  /// Long-press on an ayah opens its tafseer (same as traditional mode).
  final void Function(int surah, int verse)? onLongPressAyah;

  final int? highlightedSurah;
  final int? highlightedVerse;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color bodyColor = theme.textTheme.bodyMedium?.color ?? Colors.black;
    final TextStyle bodyStyle = TextStyle(
      fontFamily: AppPalette.amiriFontFamily,
      fontSize: fontSize,
      height: 1.9,
      color: bodyColor,
    );

    final List<_AyahRange> ranges = <_AyahRange>[];
    final List<TextSpan> ayahs = <TextSpan>[];
    int cursor = 0;
    for (int ayah = start; ayah <= end; ayah++) {
      // `getVerse` returns `aya_text` including the end-of-verse number;
      // `trim` only drops the trailing whitespace/newline (D2).
      final String text = _flowingText(quran.getVerse(surah, ayah).trim());
      final Match? number = _verseNumberPattern.firstMatch(text);
      final String body =
          number == null ? text : text.substring(0, number.start);
      final String rosette = number == null ? '' : _rosetteGlyph(surah, ayah);
      ayahs.add(
        TextSpan(
          // Same highlight color as traditional mode so the ayah whose
          // tafseer sheet is open stays visible.
          style: highlightedSurah == surah && highlightedVerse == ayah
              ? TextStyle(
                  backgroundColor: AppPalette.mainColor.withValues(alpha: 0.4),
                )
              : null,
          children: <InlineSpan>[
            TextSpan(text: body),
            if (rosette.isNotEmpty)
              TextSpan(
                // The NBSP before the rosette stays inside `body`, so the
                // rosette can never start a new line.
                text: rosette,
                style: quran.QuranTextStyles.hafsStyle(
                  fontSize: fontSize,
                  color: bodyColor,
                ),
              ),
          ],
        ),
      );
      ranges.add(_AyahRange(cursor, cursor + body.length + rosette.length, surah, ayah));
      cursor += body.length + rosette.length;
    }

    final TextSpan paragraph = TextSpan(style: bodyStyle, children: ayahs);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 3.h),
      child: LayoutBuilder(
        builder: (context, constraints) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPressStart: onLongPressAyah == null
              ? null
              : (details) {
                  final _AyahRange? range = _ayahAt(
                    paragraph,
                    details.localPosition,
                    constraints.maxWidth,
                    context,
                    ranges,
                  );
                  if (range == null) return;
                  HapticFeedback.mediumImpact();
                  onLongPressAyah!(range.surah, range.ayah);
                },
          child: Text.rich(
            paragraph,
            textAlign: TextAlign.justify,
            style: bodyStyle,
          ),
        ),
      ),
    );
  }
}

/// Maps [position] inside the paragraph laid out at [maxWidth] back to the
/// ayah whose text covers it.
_AyahRange? _ayahAt(
  TextSpan paragraph,
  Offset position,
  double maxWidth,
  BuildContext context,
  List<_AyahRange> ranges,
) {
  if (ranges.isEmpty) return null;
  final TextPainter painter = TextPainter(
    text: paragraph,
    textDirection: TextDirection.rtl,
    textAlign: TextAlign.justify,
    textScaler: MediaQuery.textScalerOf(context),
  )..layout(maxWidth: maxWidth);
  final int offset = painter.getPositionForOffset(position).offset;
  painter.dispose();
  for (final range in ranges) {
    if (offset >= range.start && offset < range.end) return range;
  }
  // A press on the empty tail below the last glyph belongs to the last
  // ayah on the paragraph.
  return ranges.last;
}
