import 'dart:math';

import 'package:azkar_app/core/enums/app_loading_status.dart';
import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:azkar_app/core/utils/app_helpers.dart';
import 'package:azkar_app/features/azkar/domain/entities/zekr_entity.dart';
import 'package:azkar_app/features/azkar/presentation/providers/azkar_provider.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hijri_date/hijri_date.dart';
import 'package:provider/provider.dart';

class DayZekrWidget extends StatefulWidget {
  const DayZekrWidget({super.key});
  @override
  State<DayZekrWidget> createState() => _DayZekrWidgetState();
}

class _DayZekrWidgetState extends State<DayZekrWidget> {
  int _currentZekrIndex = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final azkarProvider = Provider.of<AzkarProvider>(context, listen: false);
    if (azkarProvider.azkarStatus == AppLoadingStatus.loaded &&
        _currentZekrIndex == 0 &&
        azkarProvider.azkarList.isNotEmpty) {
      _currentZekrIndex = Random().nextInt(azkarProvider.azkarList.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final azkarProvider = Provider.of<AzkarProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (azkarProvider.azkarList.isEmpty) return const SizedBox();

    ZekrEntity currentZekr = azkarProvider
        .azkarList[_currentZekrIndex % azkarProvider.azkarList.length];
    // String dateString = DateFormat.yMMMMd('ar').format(DateTime.now());
    HijriDate.setLocal('ar');
    HijriDate fromGregorian = HijriDate.fromDate(DateTime.now());
    // String date = fromGregorian.fullDate();
    String dateString = '${fromGregorian.dayWeName}، '
        '${AppHelpers.getArabicNumber(fromGregorian.hDay)} '
        '${fromGregorian.longMonthName} '
        '${AppHelpers.getArabicNumber(fromGregorian.hYear)}';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25.r),
        gradient: LinearGradient(
          colors: isDark
              ? [
                  AppPalette.darkCardSurface,
                  AppPalette.darkCardSurfaceAlt,
                ]
              : [
                  AppPalette.greenGradientStart,
                  AppPalette.greenGradientEnd,
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: isDark
            ? Border.all(
                color: AppPalette.mainColor.withValues(alpha: 0.15),
                width: 1) // Subtle border for definition
            : null,
        // ظل محايد من AppPalette: الظل الأخضر القديم (mainColor 25%، offset
        // 10) كان يترك هالة ملوّنة أسفل البطاقة.
        boxShadow: AppPalette.cardShadow(Theme.of(context).brightness),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25.r),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              top: -20,
              child: Icon(
                Icons.format_quote,
                size: 100.sp,
                color: isDark
                    ? AppPalette.mainColor
                        .withValues(alpha: 0.03) // Even subtler in dark mode
                    : Colors.white.withValues(alpha: 0.05),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(15.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Container(
                          margin: EdgeInsetsDirectional.only(end: 8.w),
                          padding: EdgeInsets.symmetric(
                              horizontal: 10.w, vertical: 4.h),
                          decoration: BoxDecoration(
                            // «رقاقة» شبه بيضاء ترفع التباين فوق التدرّج الأخضر:
                            // لا الأبيض ولا الأخضر الداكن وحدهما يبلغان AA على
                            // تدرّج mainColor→greenGradientEnd.
                            color: Colors.white
                                .withValues(alpha: isDark ? 0.10 : 0.92),
                            borderRadius: BorderRadius.circular(30.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(CupertinoIcons.calendar,
                                  color: isDark
                                      ? AppPalette.darkMutedText
                                      : AppPalette.deepGreenLight,
                                  size: 14.sp),
                              SizedBox(width: 5.w),
                              Flexible(
                                child: Text(
                                  dateString,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: isDark
                                        ? AppPalette.darkMutedText
                                        : AppPalette.deepGreenLight,
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _buildHeaderIcon(
                        isDark: isDark,
                        icon: CupertinoIcons.refresh,
                        onTap: () => setState(() => _currentZekrIndex =
                            Random().nextInt(azkarProvider.azkarList.length)),
                      ),
                    ],
                  ),
                  SizedBox(height: 5.h),
                  Text(
                    currentZekr.zekr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppPalette.amiriFontFamily,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.9)
                          : Colors.white,
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w600,
                      height: 1.6,
                    ),
                    // maxLines: 5,
                    // overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 5.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _buildHeaderIcon(
                        isDark: isDark,
                        icon: CupertinoIcons.doc_on_doc,
                        onTap: () {
                          AppHelpers.copyText(currentZekr.zekr);
                        },
                      ),
                    ],
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

// Update the icon builder to handle dark mode colors
  Widget _buildHeaderIcon(
      {required bool isDark,
      required IconData icon,
      required VoidCallback onTap}) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10.r),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          padding: EdgeInsets.all(6.w),
          decoration: BoxDecoration(
            color: isDark
                ? AppPalette.mainColor.withValues(alpha: 0.1)
                : Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(icon,
              color: isDark ? AppPalette.mainColor : Colors.white, size: 18.sp),
        ),
      ),
    );
  }
}
