import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/rpg_engine/rpg_engine.dart';
import '../../../../core/theme/rpg_theme.dart';
import '../../../../core/widgets/pixel_button.dart';
import '../../../../core/widgets/pixel_card.dart';
import '../../../../core/widgets/pixel_sprites.dart';
import '../../domain/status_models.dart';

/// Live snapshot cards for Today's Mood (from `diary_days`) and Latest Weight /
/// auto-BMI (from `weight_logs` + `profile.height_cm`).
class LiveSnapshotsSection extends StatelessWidget {
  const LiveSnapshotsSection({
    super.key,
    required this.todayMood,
    required this.latestWeight,
    required this.bmi,
    required this.heightCm,
    required this.targetWeightKg,
    required this.onCheckInMood,
    required this.onLogWeight,
  });

  final DailyMoodSnapshot? todayMood;
  final WeightSnapshot? latestWeight;
  final BmiSnapshot? bmi;
  final double? heightCm;
  final double? targetWeightKg;
  final VoidCallback onCheckInMood;
  final VoidCallback onLogWeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'LIVE VITALITY & MOOD SNAPSHOTS',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: AppConstants.spaceMd),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoColumn = constraints.maxWidth >= 680;
            final moodCard = _TodayMoodCard(
              todayMood: todayMood,
              onCheckInMood: onCheckInMood,
            );
            final weightCard = _LatestWeightBmiCard(
              latestWeight: latestWeight,
              bmi: bmi,
              heightCm: heightCm,
              targetWeightKg: targetWeightKg,
              onLogWeight: onLogWeight,
            );

            if (twoColumn) {
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: moodCard),
                    const SizedBox(width: AppConstants.spaceMd),
                    Expanded(child: weightCard),
                  ],
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                moodCard,
                const SizedBox(height: AppConstants.spaceMd),
                weightCard,
              ],
            );
          },
        ),
      ],
    );
  }
}

class _TodayMoodCard extends StatelessWidget {
  const _TodayMoodCard({
    required this.todayMood,
    required this.onCheckInMood,
  });

  final DailyMoodSnapshot? todayMood;
  final VoidCallback onCheckInMood;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final mood = todayMood?.mood;
    final energy = todayMood?.energy;
    final sleep = todayMood?.sleepHours;

    return PixelCard(
      accentBarColor: palette.wis,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const PixelSprite(
                PixelSpriteType.sunDay,
                size: AppConstants.iconLg,
              ),
              const SizedBox(width: AppConstants.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "TODAY'S MOOD",
                      style: RpgTheme.pixelDisplay(
                        color: palette.wis,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      todayMood?.moodLabel ?? 'Not logged yet',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              if (mood != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surfaceAlt,
                    border: Border.all(color: palette.border, width: 1.5),
                  ),
                  child: Text(
                    '$mood / 5',
                    style: RpgTheme.pixelDisplay(
                      color: palette.wis,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          _FiveBlockMeter(
            label: 'MOOD',
            value: mood ?? 0,
            activeColor: palette.wis,
          ),
          const SizedBox(height: AppConstants.spaceSm),
          _FiveBlockMeter(
            label: 'ENERGY',
            value: energy ?? 0,
            activeColor: palette.goldFill,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Row(
            children: [
              Text(
                'Sleep:',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.ink,
                ),
              ),
              const SizedBox(width: AppConstants.spaceSm),
              Text(
                sleep != null ? '${sleep.toStringAsFixed(1)} hrs' : '-- hrs',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          PixelButton(
            label: todayMood?.hasAnyData == true
                ? 'UPDATE CHECK-IN'
                : 'DAILY CHECK-IN (+${RpgEngine.moodCheckInVitXp} VIT)',
            variant: PixelButtonVariant.secondary,
            expand: true,
            onPressed: onCheckInMood,
          ),
        ],
      ),
    );
  }
}

class _LatestWeightBmiCard extends StatelessWidget {
  const _LatestWeightBmiCard({
    required this.latestWeight,
    required this.bmi,
    required this.heightCm,
    required this.targetWeightKg,
    required this.onLogWeight,
  });

  final WeightSnapshot? latestWeight;
  final BmiSnapshot? bmi;
  final double? heightCm;
  final double? targetWeightKg;
  final VoidCallback onLogWeight;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;

    final Color bmiColor = switch (bmi?.category) {
      BmiCategory.healthy => palette.vit,
      BmiCategory.underweight => palette.intStat,
      BmiCategory.overweight => palette.gold,
      BmiCategory.obese => palette.str,
      null => palette.inkMuted,
    };

    String targetCopy = 'Set target weight in Edit Profile';
    final delta = bmi?.deltaToTargetKg;
    if (delta != null && targetWeightKg != null) {
      if (delta.abs() < 0.15) {
        targetCopy =
            'At target weight (${targetWeightKg!.toStringAsFixed(1)} kg)!';
      } else if (delta > 0) {
        targetCopy =
            '${delta.toStringAsFixed(1)} kg above ${targetWeightKg!.toStringAsFixed(1)} kg goal';
      } else {
        targetCopy =
            '${delta.abs().toStringAsFixed(1)} kg below ${targetWeightKg!.toStringAsFixed(1)} kg goal';
      }
    }

    return PixelCard(
      accentBarColor: palette.vit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const PixelSprite(
                PixelSpriteType.scaleWeight,
                size: AppConstants.iconLg,
              ),
              const SizedBox(width: AppConstants.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LATEST WEIGHT & BMI',
                      style: RpgTheme.pixelDisplay(
                        color: palette.vit,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      latestWeight != null
                          ? 'Logged ${DateFormat('MMM d, HH:mm').format(latestWeight!.loggedAt)}'
                          : 'No weight logged yet',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  decoration: BoxDecoration(
                    color: palette.surfaceAlt,
                    border: Border.all(
                      color: palette.borderSubtle,
                      width: AppConstants.pixelBorderWidth,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'WEIGHT',
                        style: RpgTheme.pixelDisplay(
                          color: palette.inkMuted,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        latestWeight != null
                            ? '${latestWeight!.weightKg.toStringAsFixed(1)} kg'
                            : '-- kg',
                        style: RpgTheme.pixelDisplay(
                          color: palette.ink,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppConstants.spaceSm),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  decoration: BoxDecoration(
                    color: palette.surfaceAlt,
                    border: Border.all(
                      color: bmi != null ? bmiColor : palette.borderSubtle,
                      width: AppConstants.pixelBorderWidth,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BMI',
                        style: RpgTheme.pixelDisplay(
                          color: palette.inkMuted,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            bmi != null ? bmi!.bmi.toStringAsFixed(1) : '--',
                            style: RpgTheme.pixelDisplay(
                              color: bmiColor,
                              fontSize: 16,
                            ),
                          ),
                          if (bmi != null) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                bmi!.categoryLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: bmiColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Text(
            heightCm == null
                ? 'Set height in Edit Profile to calculate BMI automatically.'
                : '$targetCopy • Height ${heightCm!.toStringAsFixed(0)} cm',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          PixelButton(
            label: 'LOG WEIGHT (+${RpgEngine.weightLogVitXp} VIT)',
            variant: PixelButtonVariant.primary,
            expand: true,
            onPressed: onLogWeight,
          ),
        ],
      ),
    );
  }
}

class _FiveBlockMeter extends StatelessWidget {
  const _FiveBlockMeter({
    required this.label,
    required this.value,
    required this.activeColor,
  });

  final String label;
  final int value;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    return Semantics(
      label: '$label $value out of 5',
      child: Row(
        children: [
          SizedBox(
            width: 68,
            child: Text(
              label,
              style: RpgTheme.pixelDisplay(
                color: palette.inkMuted,
                fontSize: 10,
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: List.generate(5, (idx) {
                final filled = idx < value;
                return Expanded(
                  child: Container(
                    height: 14,
                    margin: EdgeInsets.only(right: idx == 4 ? 0 : 4),
                    decoration: BoxDecoration(
                      color: filled ? activeColor : palette.surfaceAlt,
                      border: Border.all(
                        color: filled ? palette.border : palette.borderSubtle,
                        width: 1.5,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
