import 'package:azkar_app/core/constants/app_constants.dart';
import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:azkar_app/core/utils/screen_util_config.dart';
import 'package:azkar_app/di/injection_container.dart';
import 'package:azkar_app/features/qibla/presentation/providers/qibla_provider.dart';
import 'package:azkar_app/features/qibla/presentation/widgets/qibla_body.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      // GetIt provides the instance with all dependencies (UseCase/Repo) injected
      create: (context) => sl<QiblaProvider>()..init(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppConstants.qibla),
          centerTitle: true,
        ),
        body: Consumer<QiblaProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (provider.errorMessage != null) {
              return Center(
                  child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 10.h,
                children: [
                  Text(
                    provider.errorMessage!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 16.sp, color: AppPalette.errorColor),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 10.w,
                    children: [
                      _button(
                        context: context,
                        title: 'فتح الاعدادات',
                        icon: CupertinoIcons.location,
                        backgroundColor: Colors.blue.shade500,
                        onPressed: () async {
                          await Geolocator.openLocationSettings();
                        },
                      ),
                      _button(
                          context: context,
                          title: 'تحديث',
                          icon: CupertinoIcons.refresh,
                          onPressed: () {
                            provider.init();
                          }),
                    ],
                  ),
                ],
              ));
            }

            if (provider.compassUnavailable) {
              return Center(
                  child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 10.h,
                children: [
                  Icon(CupertinoIcons.compass,
                      size: 56.ah, color: Colors.grey.withValues(alpha: 0.6)),
                  Text(
                    'البوصلة غير متوفرة على هذا الجهاز',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'لا يمكن تحديد اتجاه القبلة دون مستشعر البوصلة.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13.sp, color: Colors.grey),
                  ),
                ],
              ));
            }

            return QiblaBody(
              heading: provider.currentHeading,
              difference: provider.difference,
              isAligned: provider.isAligned,
            );
          },
        ),
      ),
    );
  }

  /// زرّ بلا ارتفاع مثبَّت. `SizedBox(height: 35.h)` كان يضغط الزرّ إلى ٢٠px
  /// في الأفقي (نصف مقاسه العمودي) فتُسحق أيقونته داخل حشوة الزرّ الافتراضية،
  /// وفي الهواتف الصغيرة كان يضغطه إلى ٣٥px دون ٤٠px التي يفرضها أسلوب الزرّ.
  /// بلا قيدٍ يحكم الزرّ `minimumSize` (٤٠px) في كل الأوضاع فيبقى مضبوطاً.
  Widget _button(
      {required BuildContext context,
      required VoidCallback onPressed,
      required String title,
      required IconData icon,
      Color? backgroundColor}) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor ?? Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        elevation: 0,
      ),
      icon: Icon(icon),
      label: Text(
        title,
        style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
      ),
    );
  }
}
