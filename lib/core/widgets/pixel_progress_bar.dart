import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';
import '../theme/rpg_theme.dart';

/// Segmented RPG progress bar used for XP, Stats, Birthday Age Progress,
/// and Long-Term Goal completion.
class PixelProgressBar extends StatelessWidget {
  const PixelProgressBar({
    super.key,
    required this.progress,
    required this.fillColor,
    this.label,
    this.trailingText,
    this.height = 14,
    this.segments = 10,
    this.semanticLabel,
  });

  /// Normalized value clamped between 0.0 and 1.0.
  final double progress;
  final Color fillColor;
  final String? label;
  final String? trailingText;
  final double height;
  final int segments;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final clamped = progress.clamp(0.0, 1.0);
    final percent = (clamped * 100).round();
    final reduceMotion = context.reduceMotion;

    return Semantics(
      label: semanticLabel ?? label ?? 'Progress',
      value: '$percent%',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null || trailingText != null) ...[
            Row(
              children: [
                if (label != null)
                  Expanded(
                    child: Text(
                      label!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: RpgTheme.pixelDisplay(
                        color: palette.ink,
                        fontSize: 11,
                      ),
                    ),
                  ),
                if (trailingText != null)
                  Text(
                    trailingText!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.inkMuted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppConstants.spaceXs),
          ],
          Container(
            height: height,
            decoration: BoxDecoration(
              color: palette.surfaceAlt,
              border: Border.all(
                color: palette.border,
                width: AppConstants.pixelBorderWidth,
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final fillWidth = constraints.maxWidth * clamped;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : AppConstants.panelDuration,
                        curve: Curves.easeOutCubic,
                        width: fillWidth,
                        decoration: BoxDecoration(
                          color: fillColor,
                          border: Border(
                            top: BorderSide(
                              color: Colors.white.withValues(alpha: 0.35),
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Crisp RPG segment ticks
                    Row(
                      children: List.generate(segments, (index) {
                        return Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              border: index == segments - 1
                                  ? null
                                  : Border(
                                      right: BorderSide(
                                        color: palette.border.withValues(
                                          alpha: 0.25,
                                        ),
                                        width: 1,
                                      ),
                                    ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
