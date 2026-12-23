import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Two-option text switch for the reading mode, shown in the reader's
/// bottom bar: «تقليدي» | «بسيط» with the active mode highlighted.
///
/// Replaces the old doc icon, which looked nearly identical in both
/// states and hid the current mode in a tooltip. The labels are exactly
/// the ones the settings dropdown uses, so both controls speak the same
/// language.
class QuranModeSwitch extends StatelessWidget {
  const QuranModeSwitch({
    super.key,
    required this.isSimple,
    required this.onToggle,
  });

  /// The active mode: false = traditional, true = simple.
  final bool isSimple;

  /// Switches to the other mode. Tapping the already-active segment is a
  /// no-op (segmented-control behavior).
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(2.w),
      decoration: BoxDecoration(
        color: AppPalette.mainColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: AppPalette.mainColor.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeSegment(
            label: 'تقليدي',
            selected: !isSimple,
            onTap: isSimple ? onToggle : null,
          ),
          _ModeSegment(
            label: 'بسيط',
            selected: isSimple,
            onTap: isSimple ? null : onToggle,
          ),
        ],
      ),
    );
  }
}

/// One half of [QuranModeSwitch]: the tappable label, tinted green while
/// selected. Exposed to accessibility services with its selection state.
class _ModeSegment extends StatelessWidget {
  const _ModeSegment({
    required this.label,
    required this.selected,
    this.onTap,
  });

  final String label;
  final bool selected;

  /// Null while this segment is already the active mode.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color? bodyColor = Theme.of(context).textTheme.bodyMedium?.color;
    return Semantics(
      button: true,
      selected: selected,
      child: TextButton(
        // A no-op on the active segment keeps the pressed feedback but
        // never toggles twice.
        onPressed: onTap ?? () {},
        style: TextButton.styleFrom(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
          backgroundColor: selected
              ? AppPalette.mainColor.withValues(alpha: 0.15)
              : Colors.transparent,
          foregroundColor: selected ? AppPalette.mainColor : bodyColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
