import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/rpg_engine/rpg_engine.dart';
import '../../../core/widgets/pixel_card.dart';
import 'status_providers.dart';
import 'widgets/age_status_bar_card.dart';
import 'widgets/character_hud_card.dart';
import 'widgets/live_snapshots_section.dart';
import 'widgets/rpg_stats_grid.dart';
import 'widgets/status_dialogs.dart';

/// Milestone 2 Full Status Screen:
/// - Age Status Bar (live decimal age + next birthday countdown & progress)
/// - Character Avatar HUD (Level, XP bar, Gold, Streak, Edit Profile)
/// - Data-driven RPG Attributes (`VIT`, `WIS`, `INT`, `STR`, + custom stats)
/// - Live Health & Mood Snapshot Cards (Today's Mood + Latest Weight/auto-BMI)
class StatusScreen extends ConsumerWidget {
  const StatusScreen({super.key, this.enableLiveAgeTicker = true});

  /// Allows deterministic widget tests to disable the 1-second timer if needed.
  final bool enableLiveAgeTicker;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(statusDashboardProvider);
    final actions = ref.read(statusActionsProvider);

    return dashboardAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceLg),
          child: PixelCard(
            child: Text('Unable to load character status: $err'),
          ),
        ),
      ),
      data: (data) {
        final profile = data.profile;

        void openEditProfile() {
          showEditProfileDialog(
            context,
            profile: profile,
            onSave: ({
              displayName,
              birthdate,
              avatarId,
              heightCm,
              targetWeightKg,
            }) async {
              await actions.updateProfile(
                displayName: displayName,
                birthdate: birthdate,
                avatarId: avatarId,
                heightCm: heightCm,
                targetWeightKg: targetWeightKg,
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Character sheet updated.')),
                );
              }
            },
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spaceLg,
            AppConstants.spaceLg,
            AppConstants.spaceLg,
            72,
          ),
          children: [
            // 1. Live Age Status Bar
            AgeStatusBarCard(
              birthdate: profile.birthdate,
              enableLiveTicker: enableLiveAgeTicker,
              onEditBirthdate: openEditProfile,
            ),
            const SizedBox(height: AppConstants.spaceLg),

            // 2. Character Avatar HUD (Level / XP / Gold / Streak)
            CharacterHudCard(
              profile: profile,
              onEditProfile: openEditProfile,
            ),
            const SizedBox(height: AppConstants.spaceLg),

            // 3. Data-Driven RPG Attributes Grid (VIT / WIS / INT / STR + custom)
            RpgStatsGrid(
              stats: data.stats,
              onAddStat: () => showUpsertStatDialog(
                context,
                onSave: ({required statKey, required label, description}) async {
                  await actions.upsertStat(
                    statKey: statKey,
                    label: label,
                    description: description,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Added stat $statKey ($label).')),
                    );
                  }
                },
              ),
              onEditStat: (stat) => showUpsertStatDialog(
                context,
                existingStat: stat,
                onSave: ({required statKey, required label, description}) async {
                  await actions.upsertStat(
                    statKey: statKey,
                    label: label,
                    description: description,
                  );
                },
              ),
            ),
            const SizedBox(height: AppConstants.spaceLg),

            // 4. Live Snapshots (Today's Mood + Latest Weight / Auto-BMI)
            LiveSnapshotsSection(
              todayMood: data.todayMood,
              latestWeight: data.latestWeight,
              bmi: data.bmi,
              heightCm: profile.heightCm,
              targetWeightKg: profile.targetWeightKg,
              onCheckInMood: () => showQuickMoodDialog(
                context,
                current: data.todayMood,
                onSave: ({mood, energy, sleepHours}) async {
                  await actions.logTodayMood(
                    mood: mood,
                    energy: energy,
                    sleepHours: sleepHours,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Today's mood check-in saved!"),
                      ),
                    );
                  }
                },
              ),
              onLogWeight: () async {
                final saved = await showQuickWeightDialog(
                  context,
                  lastWeightKg: data.latestWeight?.weightKg,
                  onSave: ({required weightKg, bodyFatPct}) async {
                    await actions.logWeight(
                      weightKg: weightKg,
                      bodyFatPct: bodyFatPct,
                    );
                  },
                );
                if (saved && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Weight logged! +${RpgEngine.weightLogVitXp} VIT XP • +${RpgEngine.weightLogGold} GOLD — BMI updated.',
                      ),
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }
}
