import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/rpg_engine/rpg_engine.dart';
import '../../../../core/theme/rpg_theme.dart';
import '../../../../core/widgets/pixel_card.dart';
import '../../../../core/widgets/pixel_progress_bar.dart';
import '../../../../core/widgets/pixel_sprites.dart';

/// Live Age Status Bar showing exact decimal age, calendar age breakdown,
/// and segmented progress toward the next birthday.
class AgeStatusBarCard extends StatefulWidget {
  const AgeStatusBarCard({
    super.key,
    required this.birthdate,
    required this.onEditBirthdate,
    this.enableLiveTicker = true,
  });

  final DateTime birthdate;
  final VoidCallback onEditBirthdate;
  final bool enableLiveTicker;

  @override
  State<AgeStatusBarCard> createState() => _AgeStatusBarCardState();
}

class _AgeStatusBarCardState extends State<AgeStatusBarCard> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.enableLiveTicker) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _now = DateTime.now());
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final reduceMotion = context.reduceMotion;
    final snapshot = RpgEngine.calculateAgeStatus(
      birthdate: widget.birthdate,
      now: _now,
    );
    final pctLabel = (snapshot.progressToNextBirthday * 100).toStringAsFixed(1);
    final nextBdayFormatted = DateFormat('MMM d, yyyy').format(
      snapshot.nextBirthday,
    );

    return PixelCard(
      accentBarColor: palette.wis,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const PixelSprite(
                PixelSpriteType.cakeBirthday,
                size: AppConstants.iconLg,
              ),
              const SizedBox(width: AppConstants.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AGE STATUS BAR',
                      style: RpgTheme.pixelDisplay(
                        color: palette.wis,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Born ${DateFormat('MMM d, yyyy').format(snapshot.birthdate)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: 'Edit birthdate',
                child: Semantics(
                  button: true,
                  label: 'Edit birthdate',
                  child: InkWell(
                    onTap: widget.onEditBirthdate,
                    child: Container(
                      width: AppConstants.minTouchTarget,
                      height: AppConstants.minTouchTarget,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: palette.surfaceAlt,
                        border: Border.all(
                          color: palette.border,
                          width: AppConstants.pixelBorderWidth,
                        ),
                      ),
                      child: const PixelSprite(
                        PixelSpriteType.editQuill,
                        size: AppConstants.iconMd,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),

          // Live Exact Age Readout + Birthday Countdown Badge
          Wrap(
            spacing: AppConstants.spaceMd,
            runSpacing: AppConstants.spaceSm,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reduceMotion
                        ? '${snapshot.exactAgeYears.toStringAsFixed(3)} YEARS'
                        : '${snapshot.exactAgeYears.toStringAsFixed(8)} YEARS',
                    style: RpgTheme.pixelDisplay(
                      color: palette.ink,
                      fontSize: 16,
                    ).copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${snapshot.years}y ${snapshot.months}m ${snapshot.days}d lived',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spaceMd,
                  vertical: AppConstants.spaceSm,
                ),
                decoration: BoxDecoration(
                  color: snapshot.isBirthdayToday
                      ? palette.goldSurface
                      : palette.surfaceAlt,
                  border: Border.all(
                    color: snapshot.isBirthdayToday
                        ? palette.gold
                        : palette.border,
                    width: AppConstants.pixelBorderWidth,
                  ),
                ),
                child: Text(
                  snapshot.isBirthdayToday
                      ? 'HAPPY BIRTHDAY! LV.${snapshot.years}'
                      : '${snapshot.daysUntilNextBirthday}D TO AGE ${snapshot.turningAge}',
                  style: RpgTheme.pixelDisplay(
                    color: snapshot.isBirthdayToday
                        ? palette.gold
                        : palette.ink,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),

          PixelProgressBar(
            progress: snapshot.progressToNextBirthday,
            fillColor: palette.wis,
            label: 'NEXT BIRTHDAY ($nextBdayFormatted)',
            trailingText: '$pctLabel%',
            height: 14,
            segments: 12,
            semanticLabel:
                'Progress to age ${snapshot.turningAge}: $pctLabel percent',
          ),
        ],
      ),
    );
  }
}
