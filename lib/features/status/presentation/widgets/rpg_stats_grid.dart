import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/rpg_palette.dart';
import '../../../../core/theme/rpg_theme.dart';
import '../../../../core/widgets/pixel_button.dart';
import '../../../../core/widgets/pixel_card.dart';
import '../../../../core/widgets/pixel_progress_bar.dart';
import '../../../../core/widgets/pixel_sprites.dart';
import '../../domain/status_models.dart';

/// Data-driven RPG attribute grid (`VIT`, `WIS`, `INT`, `STR`, plus any custom
/// user-defined stats such as `CHA`).
class RpgStatsGrid extends StatelessWidget {
  const RpgStatsGrid({
    super.key,
    required this.stats,
    required this.onAddStat,
    required this.onEditStat,
  });

  final List<RpgStat> stats;
  final VoidCallback onAddStat;
  final ValueChanged<RpgStat> onEditStat;

  Color _colorForStat(String key, RpgPalette palette) {
    return switch (key.toUpperCase()) {
      'VIT' => palette.vit,
      'WIS' => palette.wis,
      'INT' => palette.intStat,
      'STR' => palette.str,
      _ => palette.gold,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'RPG ATTRIBUTES (${stats.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            PixelButton(
              label: 'ADD STAT',
              variant: PixelButtonVariant.secondary,
              leading: PixelSprite(
                PixelSpriteType.plusPixel,
                size: AppConstants.iconSm,
                primaryColor: palette.ink,
              ),
              onPressed: onAddStat,
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceMd),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 780
                ? 4
                : (constraints.maxWidth >= 420 ? 2 : 1);
            const spacing = AppConstants.spaceMd;
            final cardWidth =
                (constraints.maxWidth - (spacing * (columns - 1))) / columns;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final stat in stats)
                  SizedBox(
                    width: cardWidth,
                    child: _StatCard(
                      stat: stat,
                      accentColor: _colorForStat(stat.key, palette),
                      onTap: () => onEditStat(stat),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.stat,
    required this.accentColor,
    required this.onTap,
  });

  final RpgStat stat;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final progress = stat.progress;

    return PixelCard(
      accentBarColor: accentColor,
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      onTap: onTap,
      semanticLabel:
          '${stat.label} (${stat.key}), Level ${stat.level}, ${progress.xpInCurrentLevel} of ${progress.xpRequiredForNextLevel} XP. Tap to rename.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PixelSprite(
                stat.sprite,
                size: AppConstants.iconMd,
                primaryColor: accentColor,
              ),
              const SizedBox(width: AppConstants.spaceSm),
              Text(
                stat.key,
                style: RpgTheme.pixelDisplay(
                  color: accentColor,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.surfaceAlt,
                  border: Border.all(color: palette.borderSubtle, width: 1.5),
                ),
                child: Text(
                  'LV.${stat.level}',
                  style: RpgTheme.pixelDisplay(
                    color: palette.ink,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            stat.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 36,
            child: Text(
              stat.description.isNotEmpty ? stat.description : 'Custom RPG attribute',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          PixelProgressBar(
            progress: progress.progress,
            fillColor: accentColor,
            trailingText:
                '${progress.xpInCurrentLevel}/${progress.xpRequiredForNextLevel} XP',
            height: 10,
            segments: 6,
            semanticLabel: '${stat.label} level progress',
          ),
        ],
      ),
    );
  }
}
