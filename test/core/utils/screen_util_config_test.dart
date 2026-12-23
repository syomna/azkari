import 'package:azkar_app/core/utils/screen_util_config.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

/// يقاس المقياس الذي ينتهي به التطبيق فعلياً: `ScreenUtilInit` يتبعه
/// `initAppScreenUtil` في نفس البناء، فهذا هو المقياس الذي تراه كل الشاشات.
Future<_Probe> _probe(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  late _Probe result;
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(430, 932),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, _) {
        initAppScreenUtil(context);
        result = _Probe(
          scaleWidth: ScreenUtil().scaleWidth,
          scaleHeight: ScreenUtil().scaleHeight,
          text: 16.sp,
          width: 16.w,
          height: 16.h,
        );
        return const SizedBox.shrink();
      },
    ),
  );
  return result;
}

class _Probe {
  const _Probe({
    required this.scaleWidth,
    required this.scaleHeight,
    required this.text,
    required this.width,
    required this.height,
  });

  final double scaleWidth;
  final double scaleHeight;
  final double text;
  final double width;
  final double height;
}

void main() {
  testWidgets('portrait keeps the library default scale (no visual change)',
      (tester) async {
    final portrait = await _probe(tester, const Size(390, 844));

    // أقصر بُعد = العرض، فيُعاد نفس مقاس التصميم 360×690 كما كان قبل أي تغيير.
    expect(portrait.scaleWidth, closeTo(390 / 360, 1e-9));
    expect(portrait.height, closeTo(16 * (844 / 690), 1e-9));
    expect(portrait.text, portrait.width);
  });

  testWidgets('landscape text follows the short edge, not the raw width',
      (tester) async {
    final landscape = await _probe(tester, const Size(844, 390));

    // مقياس النص/العرض == مقياسه في الوضع العمودي لنفس الجهاز، بدل أن يصير
    // 844/360 = 2.34 (تضاعف الخط على شاشة 390px هو أصل الطفح الرأسي).
    expect(landscape.scaleWidth, closeTo(390 / 360, 1e-9));
    expect(landscape.text, closeTo(16 * (390 / 360), 1e-9));
    expect(landscape.width, landscape.text);

    // و`.h` يبقى مربوطاً بالارتفاع، فتحافظ الصفحة على ميزانيتها الرأسية.
    expect(landscape.scaleHeight, closeTo(390 / 690, 1e-9));
    expect(landscape.height, closeTo(16 * (390 / 690), 1e-9));
  });
}
