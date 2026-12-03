import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Calculated level and progress derived purely from accumulated XP.
@immutable
class LevelProgress {
  const LevelProgress({
    required this.level,
    required this.totalXp,
    required this.xpInCurrentLevel,
    required this.xpRequiredForNextLevel,
  });

  final int level;
  final int totalXp;
  final int xpInCurrentLevel;
  final int xpRequiredForNextLevel;

  double get progress => xpRequiredForNextLevel <= 0
      ? 0.0
      : (xpInCurrentLevel / xpRequiredForNextLevel).clamp(0.0, 1.0);

  int get xpRemaining =>
      math.max(0, xpRequiredForNextLevel - xpInCurrentLevel);
}

/// Exact live age breakdown and birthday countdown for the Age Status Bar.
@immutable
class AgeStatusSnapshot {
  const AgeStatusSnapshot({
    required this.birthdate,
    required this.now,
    required this.years,
    required this.months,
    required this.days,
    required this.exactAgeYears,
    required this.progressToNextBirthday,
    required this.daysUntilNextBirthday,
    required this.nextBirthday,
    required this.isBirthdayToday,
  });

  final DateTime birthdate;
  final DateTime now;
  final int years;
  final int months;
  final int days;
  final double exactAgeYears;
  final double progressToNextBirthday;
  final int daysUntilNextBirthday;
  final DateTime nextBirthday;
  final bool isBirthdayToday;

  int get turningAge => years + 1;
}

enum BmiCategory { underweight, healthy, overweight, obese }

/// Auto-calculated Body Mass Index snapshot for Status & Health screens.
@immutable
class BmiSnapshot {
  const BmiSnapshot({
    required this.bmi,
    required this.category,
    required this.weightKg,
    required this.heightCm,
    this.targetWeightKg,
  });

  final double bmi;
  final BmiCategory category;
  final double weightKg;
  final double heightCm;
  final double? targetWeightKg;

  /// Positive means current weight is above target; negative means below target.
  double? get deltaToTargetKg =>
      targetWeightKg == null ? null : weightKg - targetWeightKg!;

  String get categoryLabel => switch (category) {
    BmiCategory.underweight => 'Underweight',
    BmiCategory.healthy => 'Healthy',
    BmiCategory.overweight => 'Overweight',
    BmiCategory.obese => 'Obese',
  };
}

/// Standardized task XP & Gold reward pair.
@immutable
class RewardGrant {
  const RewardGrant({
    required this.xp,
    required this.gold,
    required this.statXp,
  });

  final int xp;
  final int gold;
  final int statXp;
}

/// Central RPG math engine: XP leveling curves, stat leveling, Gold rules,
/// Age Status Bar live calculations, and BMI classification.
///
/// Pure Dart & Web-safe so every rule is deterministically unit-testable.
abstract final class RpgEngine {
  // Standardized cross-module automation rewards (AGENTS.md Section 7)
  static const int weightLogVitXp = 15;
  static const int weightLogGold = 5;
  static const int goodThingsDailyWisXp = 30;
  static const int goodThingsDailyGold = 20;
  static const int dailyReviewWisXp = 35;
  static const int dailyReviewGold = 25;
  static const int moodCheckInVitXp = 10;
  static const int moodCheckInGold = 5;

  /// XP required to advance from [level] to `level + 1`.
  ///
  /// Curve: `100 + (L-1)*50 + (L-1)^2 * 15`
  /// L1->L2: 100 | L2->L3: 165 | L3->L4: 260 | L4->L5: 385 | L5->L6: 540
  static int xpRequiredForLevel(int level) {
    final l = math.max(1, level);
    final n = l - 1;
    return 100 + (n * 50) + (n * n * 15);
  }

  /// Derives character level & current-level XP bar progress from [totalXp].
  static LevelProgress characterProgressFromXp(int totalXp) {
    var remaining = math.max(0, totalXp);
    var level = 1;
    while (true) {
      final needed = xpRequiredForLevel(level);
      if (remaining < needed) {
        return LevelProgress(
          level: level,
          totalXp: math.max(0, totalXp),
          xpInCurrentLevel: remaining,
          xpRequiredForNextLevel: needed,
        );
      }
      remaining -= needed;
      level++;
    }
  }

  /// XP required to advance an individual RPG stat (`VIT`, `WIS`, `INT`, `STR`, ...)
  /// from [level] to `level + 1`.
  ///
  /// Curve: `60 + (L-1) * 40` (L1->L2: 60, L2->L3: 100, L3->L4: 140)
  static int statXpRequiredForLevel(int level) {
    final l = math.max(1, level);
    return 60 + ((l - 1) * 40);
  }

  /// Derives individual stat level & progress from accumulated stat [xp].
  static LevelProgress statProgressFromXp(int xp) {
    var remaining = math.max(0, xp);
    var level = 1;
    while (true) {
      final needed = statXpRequiredForLevel(level);
      if (remaining < needed) {
        return LevelProgress(
          level: level,
          totalXp: math.max(0, xp),
          xpInCurrentLevel: remaining,
          xpRequiredForNextLevel: needed,
        );
      }
      remaining -= needed;
      level++;
    }
  }

  /// Returns XP & Gold rewards for a task difficulty in `1..5`.
  static RewardGrant taskRewardForDifficulty(int difficulty) {
    final clamped = difficulty.clamp(1, 5);
    final xp = switch (clamped) {
      1 => 15,
      2 => 30,
      3 => 50,
      4 => 80,
      5 => 120,
      _ => 30,
    };
    final gold = switch (clamped) {
      1 => 10,
      2 => 20,
      3 => 35,
      4 => 55,
      5 => 85,
      _ => 20,
    };
    return RewardGrant(xp: xp, gold: gold, statXp: xp);
  }

  /// Cozy RPG rank title matching the adventurer's current [level].
  static String rankTitleForLevel(int level) {
    if (level >= 30) return 'Grand Hearthkeeper';
    if (level >= 20) return 'Master Chronicler';
    if (level >= 15) return 'Guild Vanguard';
    if (level >= 10) return 'Seasoned Wayfarer';
    if (level >= 6) return 'Lantern Scout';
    if (level >= 3) return 'Apprentice Scribe';
    return 'Novice Wanderer';
  }

  /// Computes exact live age, decimal age years, and birthday countdown.
  static AgeStatusSnapshot calculateAgeStatus({
    required DateTime birthdate,
    required DateTime now,
  }) {
    final safeNow = now.isBefore(birthdate) ? birthdate : now;
    final birthDateOnly = DateTime(
      birthdate.year,
      birthdate.month,
      birthdate.day,
    );
    final todayOnly = DateTime(safeNow.year, safeNow.month, safeNow.day);

    // Calendar years, months, days lived
    var years = todayOnly.year - birthDateOnly.year;
    var months = todayOnly.month - birthDateOnly.month;
    var days = todayOnly.day - birthDateOnly.day;

    if (days < 0) {
      final prevMonthLastDay = DateTime(todayOnly.year, todayOnly.month, 0).day;
      days += prevMonthLastDay;
      months -= 1;
    }
    if (months < 0) {
      months += 12;
      years -= 1;
    }
    if (years < 0) {
      years = 0;
      months = 0;
      days = 0;
    }

    DateTime birthdayInYear(int year) {
      final isLeap =
          (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
      final day = (birthdate.month == 2 && birthdate.day == 29 && !isLeap)
          ? 28
          : birthdate.day;
      return DateTime(year, birthdate.month, day);
    }

    final thisYearBirthday = birthdayInYear(safeNow.year);
    final isBirthdayToday =
        todayOnly.month == thisYearBirthday.month &&
        todayOnly.day == thisYearBirthday.day;

    late final DateTime lastBirthday;
    late final DateTime nextBirthday;

    if (isBirthdayToday) {
      lastBirthday = thisYearBirthday;
      nextBirthday = birthdayInYear(safeNow.year + 1);
    } else if (!safeNow.isBefore(thisYearBirthday)) {
      lastBirthday = thisYearBirthday;
      nextBirthday = birthdayInYear(safeNow.year + 1);
    } else {
      lastBirthday = birthdayInYear(safeNow.year - 1);
      nextBirthday = thisYearBirthday;
    }

    final totalYearMicros =
        nextBirthday.difference(lastBirthday).inMicroseconds;
    final elapsedMicros = safeNow.difference(lastBirthday).inMicroseconds;
    final progress = totalYearMicros <= 0
        ? 0.0
        : (elapsedMicros / totalYearMicros).clamp(0.0, 1.0);

    final exactAge = years + progress;
    final daysUntilNext = isBirthdayToday
        ? 0
        : nextBirthday.difference(todayOnly).inDays;

    return AgeStatusSnapshot(
      birthdate: birthDateOnly,
      now: safeNow,
      years: years,
      months: months,
      days: days,
      exactAgeYears: exactAge,
      progressToNextBirthday: progress,
      daysUntilNextBirthday: math.max(0, daysUntilNext),
      nextBirthday: nextBirthday,
      isBirthdayToday: isBirthdayToday,
    );
  }

  /// Calculates BMI and standard WHO classification.
  static BmiSnapshot? calculateBmi({
    required double? heightCm,
    required double? weightKg,
    double? targetWeightKg,
  }) {
    if (heightCm == null || weightKg == null) return null;
    if (heightCm <= 0 || weightKg <= 0) return null;

    final heightM = heightCm / 100.0;
    final bmi = weightKg / (heightM * heightM);

    final BmiCategory category;
    if (bmi < 18.5) {
      category = BmiCategory.underweight;
    } else if (bmi < 25.0) {
      category = BmiCategory.healthy;
    } else if (bmi < 30.0) {
      category = BmiCategory.overweight;
    } else {
      category = BmiCategory.obese;
    }

    return BmiSnapshot(
      bmi: bmi,
      category: category,
      weightKg: weightKg,
      heightCm: heightCm,
      targetWeightKg: targetWeightKg,
    );
  }
}
