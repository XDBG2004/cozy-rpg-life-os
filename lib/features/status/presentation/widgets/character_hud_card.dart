import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/rpg_theme.dart';
import '../../../../core/widgets/pixel_button.dart';
import '../../../../core/widgets/pixel_card.dart';
import '../../../../core/widgets/pixel_progress_bar.dart';
import '../../../../core/widgets/pixel_sprites.dart';
import '../../domain/status_models.dart';

/// Main Character Avatar HUD displaying pixel sprite, Level, Rank Title,
/// segmented XP bar, Gold pouch, Streak flame, and profile customization action.
class CharacterHudCard extends StatelessWidget {
  const CharacterHudCard({
    super.key,
    required this.profile,
    required this.onEditProfile,
  });

  final AdventurerProfile profile;
  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final xp = profile.levelProgress;

    return PixelCard(
      accentBarColor: palette.goldFill,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 540;

          final avatarCrest = Container(
            width: 80,
            height: 80,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: palette.goldSurface,
              border: Border.all(
                color: palette.border,
                width: AppConstants.pixelBorderWidth,
              ),
            ),
            child: PixelSprite(
              profile.avatarSprite,
              size: 60,
              semanticLabel: '${profile.displayName} pixel avatar',
            ),
          );

          final editButton = PixelButton(
            label: 'EDIT PROFILE',
            variant: PixelButtonVariant.secondary,
            leading: const PixelSprite(
              PixelSpriteType.editQuill,
              size: AppConstants.iconSm,
            ),
            onPressed: onEditProfile,
          );

          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AppConstants.spaceSm,
                          runSpacing: AppConstants.spaceXs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              profile.displayName,
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: palette.goldSurface,
                                border: Border.all(
                                  color: palette.gold,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                'LV.${profile.level}',
                                style: RpgTheme.pixelDisplay(
                                  color: palette.gold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${profile.rankTitle} • ${profile.totalXp} Total XP',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (!compact) ...[
                    const SizedBox(width: AppConstants.spaceMd),
                    editButton,
                  ],
                ],
              ),
              const SizedBox(height: AppConstants.spaceMd),
              PixelProgressBar(
                progress: xp.progress,
                fillColor: palette.goldFill,
                label: 'LEVEL ${profile.level} XP',
                trailingText:
                    '${xp.xpInCurrentLevel} / ${xp.xpRequiredForNextLevel} XP (${xp.xpRemaining} to LV.${profile.level + 1})',
                height: 16,
                segments: 10,
              ),
              const SizedBox(height: AppConstants.spaceMd),
              Wrap(
                spacing: AppConstants.spaceMd,
                runSpacing: AppConstants.spaceSm,
                children: [
                  _HudBadge(
                    sprite: PixelSpriteType.coinGold,
                    text: '${profile.gold} GOLD',
                    accentColor: palette.gold,
                  ),
                  _HudBadge(
                    sprite: PixelSpriteType.flameStreak,
                    text: '${profile.currentStreak} DAY STREAK',
                    accentColor: palette.str,
                  ),
                ],
              ),
              if (compact) ...[
                const SizedBox(height: AppConstants.spaceMd),
                editButton,
              ],
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(alignment: Alignment.centerLeft, child: avatarCrest),
                const SizedBox(height: AppConstants.spaceMd),
                details,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              avatarCrest,
              const SizedBox(width: AppConstants.spaceLg),
              Expanded(child: details),
            ],
          );
        },
      ),
    );
  }
}

class _HudBadge extends StatelessWidget {
  const _HudBadge({
    required this.sprite,
    required this.text,
    required this.accentColor,
  });

  final PixelSpriteType sprite;
  final String text;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spaceMd,
        vertical: AppConstants.spaceXs + 2,
      ),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        border: Border.all(
          color: palette.border,
          width: AppConstants.pixelBorderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixelSprite(sprite, size: AppConstants.iconSm),
          const SizedBox(width: 6),
          Text(
            text,
            style: RpgTheme.pixelDisplay(color: accentColor, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
