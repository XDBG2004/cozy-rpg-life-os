import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/widgets/pixel_sprites.dart';
import '../presentation/status_providers.dart';

/// Compact Character Status HUD state shared between the Status dashboard
/// and the persistent PC sidebar Mini Character HUD.
@immutable
class CharacterHudSnapshot {
  const CharacterHudSnapshot({
    required this.displayName,
    required this.title,
    required this.level,
    required this.xpInCurrentLevel,
    required this.xpForNextLevel,
    required this.gold,
    required this.currentStreak,
    this.avatar = PixelSpriteType.heroKnight,
  });

  final String displayName;
  final String title;
  final int level;
  final int xpInCurrentLevel;
  final int xpForNextLevel;
  final int gold;
  final int currentStreak;
  final PixelSpriteType avatar;

  double get xpProgress => xpForNextLevel <= 0
      ? 0.0
      : (xpInCurrentLevel / xpForNextLevel).clamp(0, 1);
}

/// Live Character HUD provider backed by `profileStreamProvider` + `RpgEngine`.
final characterHudProvider = Provider<CharacterHudSnapshot>((ref) {
  final user = ref.watch(currentUserProvider);
  final profile = ref.watch(profileStreamProvider).value;

  if (profile != null) {
    final progress = profile.levelProgress;
    return CharacterHudSnapshot(
      displayName: profile.displayName,
      title: user?.isDemo == true
          ? '${profile.rankTitle} (Demo)'
          : profile.rankTitle,
      level: profile.level,
      xpInCurrentLevel: progress.xpInCurrentLevel,
      xpForNextLevel: progress.xpRequiredForNextLevel,
      gold: profile.gold,
      currentStreak: profile.currentStreak,
      avatar: profile.avatarSprite,
    );
  }

  return CharacterHudSnapshot(
    displayName: user?.displayName ?? 'Adventurer',
    title: 'Novice Wanderer',
    level: 1,
    xpInCurrentLevel: 0,
    xpForNextLevel: 100,
    gold: 0,
    currentStreak: 0,
  );
});
