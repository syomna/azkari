import 'package:adhan_dart/adhan_dart.dart';
import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:azkar_app/features/azkar/presentation/providers/prayer_times_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

/// The calculation knobs shown above the prayer-time rows: the Asr madhab
/// (Shafi/Hanafi) and — while the user relies on automatic location — the
/// calculation method. A fixed city's own method wins, so that dropdown is
/// disabled there.
class PrayerCalculationSettings extends StatelessWidget {
  /// Called after a setting was saved and today's times recomputed, so the
  /// host page can reschedule notifications against the new times.
  final Future<void> Function()? onChanged;

  const PrayerCalculationSettings({super.key, this.onChanged});

  /// Arabic labels for every [CalculationMethod]; kept exhaustive so a fixed
  /// city's own method always has a matching dropdown entry.
  static const Map<CalculationMethod, String> methodLabels = {
    CalculationMethod.muslimWorldLeague: 'رابطة العالم الإسلامي',
    CalculationMethod.egyptian: 'الهيئة المصرية للمساحة',
    CalculationMethod.ummAlQura: 'أم القرى',
    CalculationMethod.dubai: 'دبي',
    CalculationMethod.qatar: 'قطر',
    CalculationMethod.kuwait: 'الكويت',
    CalculationMethod.karachi: 'جامعة العلوم الإسلامية بكراتشي',
    CalculationMethod.turkiye: 'تركيا (ديانت)',
    CalculationMethod.tehran: 'طهران',
    CalculationMethod.morocco: 'المغرب',
    CalculationMethod.tunisia: 'تونس',
    CalculationMethod.algerian: 'الجزائر',
    CalculationMethod.northAmerica: 'أمريكا الشمالية (ISNA)',
    CalculationMethod.france: 'فرنسا (UOIF)',
    CalculationMethod.singapore: 'سنغافورة',
    CalculationMethod.moonsightingCommittee: 'لجنة رؤية الهلال',
    CalculationMethod.indonesian: 'إندونيسيا',
    CalculationMethod.jordan: 'الأردن',
    CalculationMethod.gulfRegion: 'دول الخليج',
    CalculationMethod.portugal: 'البرتغال',
    CalculationMethod.russia: 'روسيا',
    CalculationMethod.jafari: 'جعفري',
    CalculationMethod.other: 'أخرى',
  };

  @override
  Widget build(BuildContext context) {
    return Consumer<PrayerTimesProvider>(
      builder: (context, provider, _) {
        final cityLocked = provider.cityName != null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(right: 8.w, bottom: 6.h),
              child: Text('إعدادات الحساب',
                  style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w900,
                      color: Colors.grey)),
            ),
            _row(
              context,
              title: 'مذهب العصر',
              child: DropdownButton<Madhab>(
                value: provider.madhab,
                isExpanded: true,
                underline: const SizedBox.shrink(),
                borderRadius: BorderRadius.circular(14.r),
                icon: const Icon(Icons.arrow_drop_down_rounded,
                    color: AppPalette.mainColor),
                items: const [
                  DropdownMenuItem(
                      value: Madhab.shafi, child: Text('شافعي')),
                  DropdownMenuItem(
                      value: Madhab.hanafi, child: Text('حنفي')),
                ],
                onChanged: (madhab) async {
                  if (madhab == null) return;
                  await provider.setMadhab(madhab);
                  await onChanged?.call();
                },
              ),
            ),
            _row(
              context,
              title: 'طريقة الحساب',
              child: DropdownButton<CalculationMethod?>(
                value: provider.effectiveMethod,
                isExpanded: true,
                underline: const SizedBox.shrink(),
                borderRadius: BorderRadius.circular(14.r),
                icon: const Icon(Icons.arrow_drop_down_rounded,
                    color: AppPalette.mainColor),
                items: [
                  const DropdownMenuItem(
                      value: null,
                      child: Text('تلقائي حسب الموقع',
                          maxLines: 1, overflow: TextOverflow.ellipsis)),
                  for (final e in methodLabels.entries)
                    DropdownMenuItem(
                        value: e.key,
                        child: Text(e.value,
                            maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
                // A fixed city computes with its own official method; only
                // automatic-location users pick one here.
                onChanged: cityLocked
                    ? null
                    : (method) async {
                        await provider.setCalculationMethod(method);
                        await onChanged?.call();
                      },
              ),
            ),
            if (cityLocked) ...[
              SizedBox(height: 2.h),
              Padding(
                padding: EdgeInsets.only(right: 8.w),
                child: Text('الطريقة محددة حسب المدينة المختارة',
                    style: TextStyle(fontSize: 11.sp, color: Colors.grey)),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _row(BuildContext context,
      {required String title, required Widget child}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: TextStyle(
                    fontSize: 14.sp, fontWeight: FontWeight.w600)),
          ),
          // Flexible (not bare): long method labels must shrink into the
          // row instead of overflowing it on narrow screens / large text.
          Flexible(child: child),
        ],
      ),
    );
  }
}
