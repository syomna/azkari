import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:azkar_app/core/utils/app_helpers.dart';
import 'package:azkar_app/core/utils/screen_util_config.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Shows the stepper-based time adjustment sheet. Returns the chosen
/// [TimeOfDay], or null if dismissed.
Future<TimeOfDay?> showTimeAdjustmentSheet({
  required BuildContext context,
  required String prayerName,
  required TimeOfDay initialTime,
}) {
  TimeOfDay? result;
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
    ),
    builder: (_) => TimeAdjustmentSheet(
      prayerName: prayerName,
      initialTime: initialTime,
      onChanged: (t) => result = t,
    ),
  ).then((_) => result);
}

class TimeAdjustmentSheet extends StatefulWidget {
  final String prayerName;
  final TimeOfDay initialTime;
  final Function(TimeOfDay) onChanged;

  const TimeAdjustmentSheet({
    super.key,
    required this.prayerName,
    required this.initialTime,
    required this.onChanged,
  });

  @override
  State<TimeAdjustmentSheet> createState() => _TimeAdjustmentSheetState();
}

class _TimeAdjustmentSheetState extends State<TimeAdjustmentSheet> {
  late int _hour;
  late int _minute;

  @override
  void initState() {
    super.initState();
    _hour = widget.initialTime.hour;
    _minute = widget.initialTime.minute;
  }

  void _updateTime(int h, int m) {
    setState(() {
      // Logic لضمان إن الساعات والدقائق تلف بشكل صحيح
      _hour = (h + 24) % 24;
      _minute = (m + 60) % 60;
    });
  }

  @override
  Widget build(BuildContext context) {
    // final period = _hour >= 12 ? 'م' : 'ص';
    final displayHour = _hour > 12 ? _hour - 12 : (_hour == 0 ? 12 : _hour);

    return SingleChildScrollView(
      // الورقة تُقاس بكامل الشاشة؛ على شاشة أفقية قصيرة (٣٦٠–٣٩٠px) ومع تكبير
      // الخط يبلغ محتوى العمود نحو ٣٧٠px، فكان يطفح بدل أن يمرّر.
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 30.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('تعديل وقت صلاة ${widget.prayerName}',
                style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold)),
            SizedBox(height: 25.h),

            // تعديل الساعات
            _buildAdjuster(
              'الساعة',
              AppHelpers.getArabicNumber(displayHour).padLeft(2, '٠'),
              onAdd: () => _updateTime(_hour + 1, _minute),
              onRemove: () => _updateTime(_hour - 1, _minute),
            ),

            SizedBox(height: 20.h),

            // تعديل الدقائق
            _buildAdjuster(
              'الدقيقة',
              AppHelpers.getArabicNumber(_minute).padLeft(2, '٠'),
              onAdd: () => _updateTime(_hour, _minute + 1),
              onRemove: () => _updateTime(_hour, _minute - 1),
            ),

            SizedBox(height: 15.h),
            _buildAmPmToggle(),

            SizedBox(height: 30.h),
            SizedBox(
              width: double.infinity,
              height: 50.ah,
              child: ElevatedButton(
                onPressed: () {
                  widget.onChanged(TimeOfDay(hour: _hour, minute: _minute));
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppPalette.mainColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15.r)),
                ),
                child: Text('حفظ التعديل',
                    style: TextStyle(
                        fontSize: 16.sp,
                        color: Colors.white,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdjuster(String label, String value,
      {required VoidCallback onAdd, required VoidCallback onRemove}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // العنوان كان Text عادياً بلا سمة مرونة، فعلى الشاشات العريضة (ورقة
        // السحب محدودة بـ 640px بينما يقيس ScreenUtil كل شيء على 430) يتجاوز
        // العنوان + أزرار التعديل العرض المتاح. Flexible يترك للخطوة أفضلية
        // ويقصّ العنوان فقط عند الضرورة القصوى.
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14.sp, color: Colors.grey.shade600),
          ),
        ),
        SizedBox(width: 8.w),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _roundButton(Icons.remove, onRemove),
            Container(
              width: 80.w,
              alignment: Alignment.center,
              child: Text(value,
                  style: TextStyle(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w900,
                      color: AppPalette.mainColor)),
            ),
            _roundButton(Icons.add, onAdd),
          ],
        ),
      ],
    );
  }

  Widget _buildAmPmToggle() {
    final isPm = _hour >= 12;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _amPmButton('ص', !isPm),
        SizedBox(width: 12.w),
        _amPmButton('م', isPm),
      ],
    );
  }

  Widget _amPmButton(String label, bool selected) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10.r),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (label == 'م' && !selected) {
              _updateTime(_hour + 12, _minute);
            } else if (label == 'ص' && !selected) {
              _updateTime(_hour - 12, _minute);
            }
          },
          child: Ink(
            // `.r` لا `.w`/`.h`: الحشو بـ`20.w` يتضاعف أفقياً في الوضع الأفقي
            // بينما النص يصغر بمقياس النص، فيصبح الزر حبّة عريضة قصيرة.
            padding: EdgeInsets.symmetric(horizontal: 20.r, vertical: 8.h),
            decoration: BoxDecoration(
              color: selected ? AppPalette.mainColor : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: selected ? Colors.white : Colors.grey.shade600)),
          ),
        ),
      ),
    );
  }

  Widget _roundButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Ink(
          // `.r` بدل `.w`: الحشو بمقياس العرض يتضاعف في الوضع الأفقي فيصير
          // الزر دائرة ٥٧px حول أيقونة ١٨px.
          padding: EdgeInsets.all(10.r),
          decoration: BoxDecoration(
            color: AppPalette.mainColor.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppPalette.mainColor, size: 24.sp),
        ),
      ),
    );
  }
}
