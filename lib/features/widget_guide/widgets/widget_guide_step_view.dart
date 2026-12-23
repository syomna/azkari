import 'package:azkar_app/core/theme/app_palette.dart';
import 'package:azkar_app/features/widget_guide/models/widget_guide_step.dart';
import 'package:azkar_app/features/widget_guide/widgets/screenshot_container.dart';
import 'package:material_ui/material_ui.dart';

class WidgetGuideStepView extends StatelessWidget {
  const WidgetGuideStepView({
    super.key,
    required this.step,
    required this.index,
  });

  final WidgetGuideStep step;
  final int index;

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    // في الوضع الأفقي (٣٩٠px ارتفاع فقط) يقسّم النصّ واللقطة عموداً الإطار
    // إلى نصفين، فتُضغط لقطة الشاشة العمودية إلى مربّع ٥٠px تقريباً. بنمط
    // جانبي يأخذ النص عرضه الطبيعي وتبقى اللقطة بارتفاع الإطار كاملاً.
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final mutedTextColor = theme.brightness == Brightness.dark
        ? AppPalette.darkMutedText
        : AppPalette.lightMutedText;

    final textChildren = <Widget>[
      if (step.isIntro) _buildNewFeatureBadge(context),
      if (step.isIntro) const SizedBox(height: 12),
      Flexible(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Text(
                step.title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 420,
                ),
                child: Text(
                  step.description,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: mutedTextColor,
                    height: 1.65,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ];

    if (isLandscape) {
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(22, 12, 22, 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(flex: 6, child: Column(children: textChildren)),
            const SizedBox(width: 16),
            Expanded(
              flex: 4,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double limit = constraints.maxHeight;
                  return Center(
                    child: ConstrainedBox(
                      // نسبة شاشة هاتف (عرض ≈ ٠٫٥٦ ارتفاع) حتى لا تمتلئ
                      // البطاقة بعرض الخلية وتصغر لقطتها إلى شريط.
                      constraints: BoxConstraints(
                        maxWidth: limit * 0.56,
                        maxHeight: limit,
                      ),
                      child: ScreenshotContainer(
                        step: step,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        22,
        12,
        22,
        4,
      ),
      child: Column(
        children: [
          ...textChildren,
          const SizedBox(height: 18),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 410,
                  maxHeight: screenHeight * 0.56,
                ),
                child: ScreenshotContainer(
                  step: step,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNewFeatureBadge(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: AppPalette.mainColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(
          color: AppPalette.mainColor.withValues(alpha: 0.14),
        ),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            size: 16,
            color: AppPalette.mainColor,
          ),
          SizedBox(width: 6),
          // النصوص بلا Flexible لا تنكمش تحت عرضها الطبيعي، فكان الشارة
          // تفيض 56px أفقياً على شاشة 320px مع نص بحجم ×2.
          Flexible(
            child: Text(
              'ميزة جديدة',
              style: TextStyle(
                color: AppPalette.mainColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
