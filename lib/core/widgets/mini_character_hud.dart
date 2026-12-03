import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/status/domain/character_hud_snapshot.dart';
import '../constants/app_constants.dart';
import '../theme/rpg_theme.dart';
import 'pixel_progress_bar.dart';
import 'pixel_sprites.dart';

/// Persistent Mini Character Status HUD anchored in the PC collapsible sidebar.
class MiniCharacterHud extends ConsumerWidget {
  const MiniCharacterHud({
    super.key,
    required this.collapsed,
    this.onTap,
  });

  final bool collapsed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.rpg;
    final hud = ref.watch(characterHudProvider);

    if (collapsed) {
      return Tooltip(
        message:
            '${hud.displayName} • LV.${hud.level} • ${hud.gold}G • ${hud.xpInCurrentLevel}/${hud.xpForNextLevel} XP',
        child: Semantics(
          button: onTap != null,
          label: 'Character ${hud.displayName}, Level ${hud.level}',
          child: InkWell(
            onTap: onTap,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                vertical: AppConstants.spaceSm,
                horizontal: AppConstants.spaceXs,
              ),
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border.all(
                  color: palette.border,
                  width: AppConstants.pixelBorderWidth,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: palette.goldSurface,
                      border: Border.all(color: palette.border, width: 1.5),
                    ),
                    child: PixelSprite(hud.avatar, size: 28),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'LV.${hud.level}',
                    style: RpgTheme.pixelDisplay(
                      color: palette.gold,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      button: onTap != null,
      label:
          'Character HUD: ${hud.displayName}, Level ${hud.level}, ${hud.gold} gold, ${hud.currentStreak} day streak',
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border.all(
              color: palette.border,
              width: AppConstants.pixelBorderWidth,
            ),
            boxShadow: [
              BoxShadow(
                color: palette.shadow.withValues(alpha: 0.25),
                offset: const Offset(2, 2),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: palette.goldSurface,
                      border: Border.all(
                        color: palette.border,
                        width: AppConstants.pixelBorderWidth,
                      ),
                    ),
                    child: PixelSprite(hud.avatar, size: 32),
                  ),
                  const SizedBox(width: AppConstants.spaceMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hud.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: palette.goldSurface,
                            border: Border.all(color: palette.gold, width: 1.5),
                          ),
                          child: Text(
                            'LV.${hud.level}',
                            style: RpgTheme.pixelDisplay(
                              color: palette.gold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceMd),
              PixelProgressBar(
                progress: hud.xpProgress,
                fillColor: palette.goldFill,
                label: 'XP',
                trailingText: '${hud.xpInCurrentLevel}/${hud.xpForNextLevel}',
                height: 12,
                segments: 8,
              ),
              const SizedBox(height: AppConstants.spaceSm),
              Row(
                children: [
                  PixelSprite(
                    PixelSpriteType.coinGold,
                    size: AppConstants.iconSm,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${hud.gold}G',
                    style: RpgTheme.pixelDisplay(
                      color: palette.gold,
                      fontSize: 11,
                    ),
                  ),
                  const Spacer(),
                  PixelSprite(
                    PixelSpriteType.flameStreak,
                    size: AppConstants.iconSm,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${hud.currentStreak}d',
                    style: RpgTheme.pixelDisplay(
                      color: palette.str,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
