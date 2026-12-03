import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/rpg_engine/rpg_engine.dart';
import '../../../core/widgets/pixel_sprites.dart';

/// User profile mapped to `users/{uid}/profile/main` (AGENTS.md Section 6).
@immutable
class AdventurerProfile {
  const AdventurerProfile({
    required this.displayName,
    required this.birthdate,
    required this.avatarId,
    required this.totalXp,
    required this.gold,
    required this.currentStreak,
    this.targetWeightKg,
    this.heightCm,
  });

  final String displayName;
  final DateTime birthdate;
  final String avatarId;
  final int totalXp;
  final int gold;
  final int currentStreak;
  final double? targetWeightKg;
  final double? heightCm;

  /// Authoritative RPG level progression derived directly from atomic `total_xp`.
  LevelProgress get levelProgress => RpgEngine.characterProgressFromXp(totalXp);

  int get level => levelProgress.level;

  String get rankTitle => RpgEngine.rankTitleForLevel(level);

  PixelSpriteType get avatarSprite => avatarSpriteFromId(avatarId);

  AdventurerProfile copyWith({
    String? displayName,
    DateTime? birthdate,
    String? avatarId,
    int? totalXp,
    int? gold,
    int? currentStreak,
    double? targetWeightKg,
    bool clearTargetWeight = false,
    double? heightCm,
    bool clearHeight = false,
  }) {
    return AdventurerProfile(
      displayName: displayName ?? this.displayName,
      birthdate: birthdate ?? this.birthdate,
      avatarId: avatarId ?? this.avatarId,
      totalXp: totalXp ?? this.totalXp,
      gold: gold ?? this.gold,
      currentStreak: currentStreak ?? this.currentStreak,
      targetWeightKg: clearTargetWeight
          ? null
          : (targetWeightKg ?? this.targetWeightKg),
      heightCm: clearHeight ? null : (heightCm ?? this.heightCm),
    );
  }

  factory AdventurerProfile.fromFirestore(
    Map<String, dynamic> map, {
    required String fallbackName,
  }) {
    DateTime parsedBirthdate = DateTime(1999, 6, 15);
    final rawBirth = map['birthdate'];
    if (rawBirth is Timestamp) {
      parsedBirthdate = rawBirth.toDate();
    } else if (rawBirth is String) {
      parsedBirthdate = DateTime.tryParse(rawBirth) ?? parsedBirthdate;
    }

    return AdventurerProfile(
      displayName: (map['display_name'] as String?)?.trim().isNotEmpty == true
          ? (map['display_name'] as String).trim()
          : fallbackName,
      birthdate: parsedBirthdate,
      avatarId: (map['avatar_id'] as String?) ?? 'knight',
      totalXp: (map['total_xp'] as num?)?.toInt() ?? 0,
      gold: (map['gold'] as num?)?.toInt() ?? 0,
      currentStreak: (map['current_streak'] as num?)?.toInt() ?? 0,
      targetWeightKg: (map['target_weight_kg'] as num?)?.toDouble(),
      heightCm: (map['height_cm'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toInitialFirestoreMap() => <String, dynamic>{
    'display_name': displayName,
    'birthdate': birthdate.toIso8601String(),
    'avatar_id': avatarId,
    'total_xp': totalXp,
    'level': level,
    'gold': gold,
    'current_streak': currentStreak,
    if (targetWeightKg != null) 'target_weight_kg': targetWeightKg,
    if (heightCm != null) 'height_cm': heightCm,
  };
}

/// Data-driven RPG stat mapped to `users/{uid}/stats/{stat_key}`.
///
/// Ships with `VIT`, `WIS`, `INT`, `STR`, and supports custom user-defined stats
/// (e.g., `CHA`) or renamed labels.
@immutable
class RpgStat {
  const RpgStat({
    required this.key,
    required this.label,
    required this.xp,
    this.description = '',
    this.isDefault = false,
    this.sortOrder = 99,
  });

  final String key;
  final String label;
  final int xp;
  final String description;
  final bool isDefault;
  final int sortOrder;

  LevelProgress get progress => RpgEngine.statProgressFromXp(xp);

  int get level => progress.level;

  PixelSpriteType get sprite => switch (key.toUpperCase()) {
    'VIT' => PixelSpriteType.heartVit,
    'WIS' => PixelSpriteType.scrollWis,
    'INT' => PixelSpriteType.crystalInt,
    'STR' => PixelSpriteType.axeStr,
    _ => PixelSpriteType.starCustom,
  };

  RpgStat copyWith({
    String? label,
    int? xp,
    String? description,
    int? sortOrder,
  }) {
    return RpgStat(
      key: key,
      label: label ?? this.label,
      xp: xp ?? this.xp,
      description: description ?? this.description,
      isDefault: isDefault,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  factory RpgStat.fromFirestore(String key, Map<String, dynamic> map) {
    final upper = key.toUpperCase();
    final defaults = defaultStatsMap[upper];
    return RpgStat(
      key: upper,
      label: (map['label'] as String?)?.trim().isNotEmpty == true
          ? (map['label'] as String).trim()
          : (defaults?.label ?? upper),
      xp: (map['xp'] as num?)?.toInt() ?? 0,
      description: (map['description'] as String?) ??
          (defaults?.description ?? 'Custom attribute'),
      isDefault: defaults != null,
      sortOrder: (map['sort_order'] as num?)?.toInt() ??
          (defaults?.sortOrder ?? 50),
    );
  }

  Map<String, dynamic> toInitialFirestoreMap() => <String, dynamic>{
    'label': label,
    'xp': xp,
    'level': level,
    'description': description,
    'sort_order': sortOrder,
  };

  static const List<RpgStat> defaults = [
    RpgStat(
      key: 'VIT',
      label: 'Vitality',
      xp: 0,
      description: 'Physical health, weight logs, vaccines & sleep',
      isDefault: true,
      sortOrder: 0,
    ),
    RpgStat(
      key: 'WIS',
      label: 'Wisdom',
      xp: 0,
      description: 'Diary, 复盘 (Daily Review) & 3件好事',
      isDefault: true,
      sortOrder: 1,
    ),
    RpgStat(
      key: 'INT',
      label: 'Intelligence',
      xp: 0,
      description: 'Learning, coding, studying & focus work',
      isDefault: true,
      sortOrder: 2,
    ),
    RpgStat(
      key: 'STR',
      label: 'Strength',
      xp: 0,
      description: 'Workouts, sports & physically active tasks',
      isDefault: true,
      sortOrder: 3,
    ),
  ];

  static final Map<String, RpgStat> defaultStatsMap = {
    for (final stat in defaults) stat.key: stat,
  };
}

/// Today's daily mood/energy/sleep snapshot from `users/{uid}/diary_days/{YYYY-MM-DD}`.
@immutable
class DailyMoodSnapshot {
  const DailyMoodSnapshot({
    required this.dateKey,
    this.mood,
    this.energy,
    this.sleepHours,
    this.updatedAt,
  });

  final String dateKey;
  final int? mood; // 1..5
  final int? energy; // 1..5
  final double? sleepHours;
  final DateTime? updatedAt;

  bool get hasAnyData => mood != null || energy != null || sleepHours != null;

  String get moodLabel => switch (mood) {
    1 => 'Weary',
    2 => 'Low',
    3 => 'Steady',
    4 => 'Cozy',
    5 => 'Radiant',
    _ => 'Not logged yet',
  };

  DailyMoodSnapshot copyWith({
    int? mood,
    int? energy,
    double? sleepHours,
    DateTime? updatedAt,
  }) {
    return DailyMoodSnapshot(
      dateKey: dateKey,
      mood: mood ?? this.mood,
      energy: energy ?? this.energy,
      sleepHours: sleepHours ?? this.sleepHours,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory DailyMoodSnapshot.fromFirestore(
    String dateKey,
    Map<String, dynamic> map,
  ) {
    DateTime? updated;
    final rawUpdated = map['updated_at'];
    if (rawUpdated is Timestamp) {
      updated = rawUpdated.toDate();
    } else if (rawUpdated is String) {
      updated = DateTime.tryParse(rawUpdated);
    }
    return DailyMoodSnapshot(
      dateKey: dateKey,
      mood: (map['mood'] as num?)?.toInt(),
      energy: (map['energy'] as num?)?.toInt(),
      sleepHours: (map['sleep_hours'] as num?)?.toDouble(),
      updatedAt: updated,
    );
  }
}

/// Latest logged body weight entry from `users/{uid}/weight_logs/{id}`.
@immutable
class WeightSnapshot {
  const WeightSnapshot({
    required this.id,
    required this.weightKg,
    required this.loggedAt,
    this.bodyFatPct,
  });

  final String id;
  final double weightKg;
  final double? bodyFatPct;
  final DateTime loggedAt;

  factory WeightSnapshot.fromFirestore(String id, Map<String, dynamic> map) {
    DateTime logged = DateTime.now();
    final rawLogged = map['logged_at'];
    if (rawLogged is Timestamp) {
      logged = rawLogged.toDate();
    } else if (rawLogged is String) {
      logged = DateTime.tryParse(rawLogged) ?? logged;
    }
    return WeightSnapshot(
      id: id,
      weightKg: (map['weight_kg'] as num?)?.toDouble() ?? 0,
      bodyFatPct: (map['body_fat_pct'] as num?)?.toDouble(),
      loggedAt: logged,
    );
  }
}

/// Aggregated Status screen state combining profile, stats, mood, weight & BMI.
@immutable
class StatusDashboardData {
  const StatusDashboardData({
    required this.profile,
    required this.stats,
    this.todayMood,
    this.latestWeight,
  });

  final AdventurerProfile profile;
  final List<RpgStat> stats;
  final DailyMoodSnapshot? todayMood;
  final WeightSnapshot? latestWeight;

  BmiSnapshot? get bmi => RpgEngine.calculateBmi(
    heightCm: profile.heightCm,
    weightKg: latestWeight?.weightKg,
    targetWeightKg: profile.targetWeightKg,
  );
}
