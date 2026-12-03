import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_constants.dart';
import '../services/firestore_service.dart';
import '../theme/rpg_theme.dart';
import 'pixel_sprites.dart';

/// Subtle RPG sync-status crystal in the shell header.
///
/// Always displays both color-coded pixel gem AND concise text label so status
/// never relies on color alone.
class SyncStatusGem extends ConsumerWidget {
  const SyncStatusGem({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.rpg;
    final syncStatus = ref.watch(syncStatusProvider);

    final (Color gemColor, String shortLabel) = switch (syncStatus.state) {
      SyncState.synced => (palette.syncOk, 'SYNCED'),
      SyncState.syncing => (palette.syncQueued, 'SYNCING'),
      SyncState.offlineQueued => (palette.syncQueued, 'QUEUED'),
      SyncState.demoMode => (palette.wis, 'LOCAL DEMO'),
    };

    return Tooltip(
      message: syncStatus.detail,
      child: Semantics(
        label: 'Sync status: $shortLabel. ${syncStatus.detail}',
        child: Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spaceSm,
            vertical: AppConstants.spaceXs,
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
              PixelSprite(
                PixelSpriteType.gemSync,
                size: AppConstants.iconSm,
                primaryColor: gemColor,
                accentColor: palette.border,
              ),
              if (!compact) ...[
                const SizedBox(width: 6),
                Text(
                  shortLabel,
                  style: RpgTheme.pixelDisplay(
                    color: palette.ink,
                    fontSize: 10,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
