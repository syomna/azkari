import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart' as quran;

/// وضع القراءة البسيط للمصحف: 604 صفحة كما في المصحف المطبوع (D1) لكن
/// بنصّ الآيات فقط — بلا زخرفة الصفوف ولا الصور الخلفية — مع هوامش أوسع
/// وحجم خطّ مطلق يضبطه المستخدم من `QuranReadingPreferences` (D4).
///
/// لا يمسّ هذا العرض `getVerse()`/`aya_text` (D2): النصّ يقرأ من المصدر
/// نفسه الذي يقرأ منه الوضع التقليدي.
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

  /// نفس الـPageController المستخدم في الوضع التقليدي — تبديل الوضع يُسقط
  /// الـPageView ويعيد بناء موضعه، فنقفز لصفحة القراءة الحالية بعد الإطار
  /// (انظر §3 من خطة الوضع البسيط).
  final PageController pageController;

  /// حجم خطّ الآيات بـ`sp` المطلق قبل ضرب مقياس النظام العام فوقه.
  final double fontSize;

  /// يُبلَّغ برقم الصفحة (1..604) — نفس توقيع `QuranPageView`.
  final ValueChanged<int>? onPageChanged;

  /// ضغط مطوّل على آية: يفتح تفسيرها (نفس سلوك الوضع التقليدي).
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

/// صفحة واحدة في الوضع البسيط: آيات الصفحة كما هي في المصحف المطبوع،
/// تُقرأ عمودياً عند تجاوزها ارتفاع الشاشة (بحجم خطّ كبير مثلاً).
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
        // البسملة ليست آية في باقي السور، ولا تُكرَّر في الفاتحة (آيتها
        // الأولى هي البسملة) ولا في التوبة (لا بسملة لها).
        if (surah != 1 && surah != 9)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 6.h),
            child: Text(
              'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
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
    // `getVerse` يعيد `aya_text` بما يحتوي رمز نهاية الآية؛ `trim` يزيل
    // المسافة/السطر النهائي فقط ولا يغيّر النصّ (D2).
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
            // نفس لون تظليل الوضع التقليدي ليبقى الآية المفتوح تفسيرها
            // واضحة أثناء عرض الورقة.
            backgroundColor: isHighlighted
                ? AppPalette.mainColor.withValues(alpha: 0.4)
                : null,
          ),
        ),
      ),
    );
  }
}
