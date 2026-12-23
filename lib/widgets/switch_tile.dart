import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class SwitchTile extends StatelessWidget {
  const SwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(
        title,
        style: TextStyle(fontSize: 15.sp),
      ),
      tileColor: Colors.transparent,
      activeThumbColor: AppPalette.mainColor,
      value: value,
      onChanged: onChanged,
    );
  }
}
