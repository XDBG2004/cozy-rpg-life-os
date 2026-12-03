import 'package:cozy_rpg_life_os/core/rpg_engine/rpg_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RpgEngine XP & Stat Leveling Curves', () {
    test('character XP curve progresses cleanly across levels', () {
      expect(RpgEngine.xpRequiredForLevel(1), 100);
      expect(RpgEngine.xpRequiredForLevel(2), 165);
      expect(RpgEngine.xpRequiredForLevel(3), 260);

      final lv1 = RpgEngine.characterProgressFromXp(0);
      expect(lv1.level, 1);
      expect(lv1.xpInCurrentLevel, 0);
      expect(lv1.xpRequiredForNextLevel, 100);

      final lv2 = RpgEngine.characterProgressFromXp(100);
      expect(lv2.level, 2);
      expect(lv2.xpInCurrentLevel, 0);
      expect(lv2.xpRequiredForNextLevel, 165);

      // 100 (L1) + 165 (L2) = 265 -> 325 XP is Level 3 with 60/260 progress
      final lv3 = RpgEngine.characterProgressFromXp(325);
      expect(lv3.level, 3);
      expect(lv3.xpInCurrentLevel, 60);
      expect(lv3.xpRequiredForNextLevel, 260);
      expect(lv3.xpRemaining, 200);
    });

    test('stat XP curve scales per attribute', () {
      expect(RpgEngine.statXpRequiredForLevel(1), 60);
      expect(RpgEngine.statXpRequiredForLevel(2), 100);
      expect(RpgEngine.statXpRequiredForLevel(3), 140);

      final statLv3 = RpgEngine.statProgressFromXp(185);
      expect(statLv3.level, 3);
      expect(statLv3.xpInCurrentLevel, 25);
      expect(statLv3.xpRequiredForNextLevel, 140);
    });

    test('negative XP clamps safely to Level 1', () {
      final clamped = RpgEngine.characterProgressFromXp(-50);
      expect(clamped.level, 1);
      expect(clamped.xpInCurrentLevel, 0);
    });

    test('task difficulty 1..5 yields scaled XP and Gold', () {
      final easy = RpgEngine.taskRewardForDifficulty(1);
      final boss = RpgEngine.taskRewardForDifficulty(5);
      expect(easy.xp, lessThan(boss.xp));
      expect(easy.gold, lessThan(boss.gold));
    });
  });

  group('RpgEngine Age Status Bar math', () {
    test('calculates exact calendar years, months, days and countdown', () {
      final snapshot = RpgEngine.calculateAgeStatus(
        birthdate: DateTime(2000, 6, 15),
        now: DateTime(2026, 12, 2, 12, 0),
      );

      expect(snapshot.years, 26);
      expect(snapshot.months, 5);
      expect(snapshot.days, 17);
      expect(snapshot.isBirthdayToday, isFalse);
      expect(snapshot.turningAge, 27);
      expect(snapshot.nextBirthday, DateTime(2027, 6, 15));
      expect(snapshot.daysUntilNextBirthday, 195);
      expect(snapshot.progressToNextBirthday, greaterThan(0.45));
      expect(snapshot.progressToNextBirthday, lessThan(0.50));
      expect(snapshot.exactAgeYears, greaterThan(26.45));
    });

    test('handles birthday today accurately', () {
      final snapshot = RpgEngine.calculateAgeStatus(
        birthdate: DateTime(1998, 12, 2),
        now: DateTime(2026, 12, 2, 0, 0),
      );

      expect(snapshot.years, 28);
      expect(snapshot.months, 0);
      expect(snapshot.days, 0);
      expect(snapshot.isBirthdayToday, isTrue);
      expect(snapshot.daysUntilNextBirthday, 0);
      expect(snapshot.progressToNextBirthday, closeTo(0.0, 0.001));
    });

    test('handles leap-day birthdate (Feb 29) in non-leap year', () {
      final snapshot = RpgEngine.calculateAgeStatus(
        birthdate: DateTime(2000, 2, 29),
        now: DateTime(2025, 3, 1),
      );

      expect(snapshot.years, 25);
      expect(snapshot.nextBirthday, DateTime(2026, 2, 28));
    });
  });

  group('RpgEngine BMI calculation', () {
    test('classifies underweight, healthy, overweight, obese accurately', () {
      final healthy = RpgEngine.calculateBmi(
        heightCm: 172,
        weightKg: 66.4,
        targetWeightKg: 65.0,
      );
      expect(healthy, isNotNull);
      expect(healthy!.bmi, closeTo(22.44, 0.05));
      expect(healthy.category, BmiCategory.healthy);
      expect(healthy.deltaToTargetKg, closeTo(1.4, 0.01));

      expect(
        RpgEngine.calculateBmi(heightCm: 175, weightKg: 52)?.category,
        BmiCategory.underweight,
      );
      expect(
        RpgEngine.calculateBmi(heightCm: 170, weightKg: 78)?.category,
        BmiCategory.overweight,
      );
      expect(
        RpgEngine.calculateBmi(heightCm: 170, weightKg: 95)?.category,
        BmiCategory.obese,
      );
      expect(
        RpgEngine.calculateBmi(heightCm: null, weightKg: 70),
        isNull,
      );
    });
  });
}
