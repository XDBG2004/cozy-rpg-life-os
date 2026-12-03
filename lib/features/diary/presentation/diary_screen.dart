import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/rpg_engine/rpg_engine.dart';
import '../../../core/theme/rpg_theme.dart';
import '../../../core/widgets/pixel_button.dart';
import '../../../core/widgets/pixel_card.dart';
import '../../../core/widgets/pixel_progress_bar.dart';
import '../../../core/widgets/pixel_sprites.dart';
import '../../tasks/domain/task_models.dart';
import '../domain/diary_models.dart';
import 'diary_providers.dart';

/// Milestone 4 — Date-Navigable Daily Reflection Hub:
/// - Daily Status Record (Mood, Energy, Sleep)
/// - Auto-pulled Completed Tasks from `task_logs`
/// - Conflict-proof UUID blocks for Daily Activities, 3件好事, and 复盘
/// - Responsive PC (`>= 800px`) two-column layout beside Completed Tasks & Status
class DiaryScreen extends ConsumerStatefulWidget {
  const DiaryScreen({super.key});

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen> {
  final _activityCtrl = TextEditingController();
  final _goodThingCtrl = TextEditingController();
  final _reviewCtrl = TextEditingController();
  ReviewSection _selectedReviewSection = ReviewSection.wentWell;

  @override
  void dispose() {
    _activityCtrl.dispose();
    _goodThingCtrl.dispose();
    _reviewCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitEntry({
    required DiaryEntryType type,
    required TextEditingController controller,
    ReviewSection? section,
  }) async {
    final text = controller.text.trim();
    if (text.isEmpty) return;

    final bonus = await ref.read(diaryActionsProvider).addEntry(
      entryType: type,
      content: text,
      reviewSection: section,
    );
    controller.clear();

    if (!mounted) return;
    if (bonus != null) {
      final label = type == DiaryEntryType.goodThing
          ? '3件好事 Complete!'
          : 'Daily 复盘 Logged!';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$label +${bonus.$1} WIS XP • +${bonus.$2} GOLD unlocked!',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final selectedDate = ref.watch(selectedDiaryDateProvider);
    final dateNotifier = ref.read(selectedDiaryDateProvider.notifier);
    final dayRecord =
        ref.watch(diaryDayRecordProvider).value ??
        DiaryDayRecord(dateKey: ref.watch(selectedDiaryDateKeyProvider));
    final entries =
        ref.watch(diaryEntriesForSelectedDateProvider).value ?? const [];
    final completedTasks = ref.watch(completedTasksForSelectedDiaryDateProvider);
    final actions = ref.read(diaryActionsProvider);

    final activities = entries
        .where((e) => e.entryType == DiaryEntryType.activity)
        .toList();
    final goodThings = entries
        .where((e) => e.entryType == DiaryEntryType.goodThing)
        .toList();
    final reviews = entries
        .where((e) => e.entryType == DiaryEntryType.review)
        .toList();

    final now = DateTime.now();
    final isToday =
        selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;

    final statusCard = _DailyStatusCard(
      record: dayRecord,
      onMoodTap: (m) => actions.updateStatus(mood: m),
      onEnergyTap: (e) => actions.updateStatus(energy: e),
      onSleepChange: (hrs) => actions.updateStatus(sleepHours: hrs),
    );

    final completedTasksCard = _CompletedTasksCard(
      completedTasks: completedTasks,
    );

    final activitiesCard = _ActivitiesCard(
      activities: activities,
      controller: _activityCtrl,
      onAdd: () => _submitEntry(
        type: DiaryEntryType.activity,
        controller: _activityCtrl,
      ),
      onDelete: actions.deleteEntry,
    );

    final goodThingsCard = _ThreeGoodThingsCard(
      goodThings: goodThings,
      bonusClaimed: dayRecord.goodThingsBonusClaimed,
      controller: _goodThingCtrl,
      onAdd: () => _submitEntry(
        type: DiaryEntryType.goodThing,
        controller: _goodThingCtrl,
      ),
      onDelete: actions.deleteEntry,
    );

    final reviewCard = _DailyReviewCard(
      reviews: reviews,
      bonusClaimed: dayRecord.reviewBonusClaimed,
      selectedSection: _selectedReviewSection,
      onSectionChanged: (s) => setState(() => _selectedReviewSection = s),
      controller: _reviewCtrl,
      onAdd: () => _submitEntry(
        type: DiaryEntryType.review,
        controller: _reviewCtrl,
        section: _selectedReviewSection,
      ),
      onDelete: actions.deleteEntry,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Date Navigation Header Bar
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spaceLg,
            AppConstants.spaceMd,
            AppConstants.spaceLg,
            AppConstants.spaceSm,
          ),
          child: PixelCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spaceMd,
              vertical: AppConstants.spaceSm,
            ),
            showShadow: false,
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous day',
                  onPressed: dateNotifier.previousDay,
                  icon: Icon(Icons.chevron_left, color: palette.ink),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) dateNotifier.selectDate(picked);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DateFormat('EEEE, MMM d, yyyy')
                                .format(selectedDate)
                                .toUpperCase(),
                            textAlign: TextAlign.center,
                            style: RpgTheme.pixelDisplay(
                              color: palette.ink,
                              fontSize: 12,
                            ),
                          ),
                          if (isToday)
                            Text(
                              'TODAY',
                              style: RpgTheme.pixelDisplay(
                                color: palette.wis,
                                fontSize: 9,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!isToday) ...[
                  PixelButton(
                    label: 'TODAY',
                    variant: PixelButtonVariant.secondary,
                    onPressed: dateNotifier.goToday,
                  ),
                  const SizedBox(width: AppConstants.spaceXs),
                ],
                IconButton(
                  tooltip: 'Next day',
                  onPressed: dateNotifier.nextDay,
                  icon: Icon(Icons.chevron_right, color: palette.ink),
                ),
              ],
            ),
          ),
        ),

        // Responsive Workspace: Two-Column on PC (>= 800px), Single-Column on Mobile
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop =
                  constraints.maxWidth >= AppConstants.desktopBreakpoint;

              if (isDesktop) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.spaceLg,
                    AppConstants.spaceSm,
                    AppConstants.spaceLg,
                    80,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left Column: Daily Status + Auto-Pulled Completed Tasks + Quick Activities
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            statusCard,
                            const SizedBox(height: AppConstants.spaceMd),
                            completedTasksCard,
                            const SizedBox(height: AppConstants.spaceMd),
                            activitiesCard,
                          ],
                        ),
                      ),
                      const SizedBox(width: AppConstants.spaceLg),
                      // Right Column: 3件好事 + 复盘 Reflection Editor
                      Expanded(
                        flex: 6,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            goodThingsCard,
                            const SizedBox(height: AppConstants.spaceMd),
                            reviewCard,
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spaceLg,
                  AppConstants.spaceSm,
                  AppConstants.spaceLg,
                  80,
                ),
                children: [
                  statusCard,
                  const SizedBox(height: AppConstants.spaceMd),
                  completedTasksCard,
                  const SizedBox(height: AppConstants.spaceMd),
                  goodThingsCard,
                  const SizedBox(height: AppConstants.spaceMd),
                  reviewCard,
                  const SizedBox(height: AppConstants.spaceMd),
                  activitiesCard,
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DailyStatusCard extends StatelessWidget {
  const _DailyStatusCard({
    required this.record,
    required this.onMoodTap,
    required this.onEnergyTap,
    required this.onSleepChange,
  });

  final DiaryDayRecord record;
  final ValueChanged<int> onMoodTap;
  final ValueChanged<int> onEnergyTap;
  final ValueChanged<double> onSleepChange;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final sleep = record.sleepHours ?? 7.5;

    return PixelCard(
      accentBarColor: palette.vit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const PixelSprite(PixelSpriteType.sunDay, size: 20),
              const SizedBox(width: AppConstants.spaceSm),
              Text(
                'DAILY STATUS RECORD',
                style: RpgTheme.pixelDisplay(color: palette.vit, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          _RatingSelector(
            label: 'MOOD',
            value: record.mood ?? 0,
            color: palette.wis,
            onSelect: onMoodTap,
          ),
          const SizedBox(height: AppConstants.spaceSm),
          _RatingSelector(
            label: 'ENERGY',
            value: record.energy ?? 0,
            color: palette.goldFill,
            onSelect: onEnergyTap,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Row(
            children: [
              Text(
                'SLEEP',
                style: RpgTheme.pixelDisplay(
                  color: palette.inkMuted,
                  fontSize: 10,
                ),
              ),
              const Spacer(),
              _MiniStepperButton(
                icon: Icons.remove,
                tooltip: 'Decrease sleep 0.5h',
                onTap: () => onSleepChange((sleep - 0.5).clamp(0.0, 20.0)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  '${sleep.toStringAsFixed(1)} hrs',
                  style: RpgTheme.pixelDisplay(
                    color: palette.ink,
                    fontSize: 12,
                  ),
                ),
              ),
              _MiniStepperButton(
                icon: Icons.add,
                tooltip: 'Increase sleep 0.5h',
                onTap: () => onSleepChange((sleep + 0.5).clamp(0.0, 20.0)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RatingSelector extends StatelessWidget {
  const _RatingSelector({
    required this.label,
    required this.value,
    required this.color,
    required this.onSelect,
  });

  final String label;
  final int value;
  final Color color;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    return Row(
      children: [
        SizedBox(
          width: 62,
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
              final score = idx + 1;
              final active = score <= value;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: idx == 4 ? 0 : 4),
                  child: Semantics(
                    button: true,
                    selected: value == score,
                    label: 'Set $label to $score',
                    child: InkWell(
                      onTap: () => onSelect(score),
                      child: Container(
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active ? color : palette.surfaceAlt,
                          border: Border.all(
                            color: active
                                ? palette.border
                                : palette.borderSubtle,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          '$score',
                          style: RpgTheme.pixelDisplay(
                            color: active ? palette.onAccent : palette.inkMuted,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _MiniStepperButton extends StatelessWidget {
  const _MiniStepperButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.surfaceAlt,
            border: Border.all(color: palette.border, width: 1.5),
          ),
          child: Icon(icon, size: 18, color: palette.ink),
        ),
      ),
    );
  }
}

class _CompletedTasksCard extends StatelessWidget {
  const _CompletedTasksCard({required this.completedTasks});

  final List<TaskCompletionLog> completedTasks;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    return PixelCard(
      accentBarColor: palette.goldFill,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const PixelSprite(PixelSpriteType.swordTasks, size: 20),
              const SizedBox(width: AppConstants.spaceSm),
              Expanded(
                child: Text(
                  'COMPLETED TASKS (${completedTasks.length})',
                  style: RpgTheme.pixelDisplay(
                    color: palette.gold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Auto-pulled from Quest Board task logs.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          if (completedTasks.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              decoration: BoxDecoration(
                color: palette.surfaceAlt,
                border: Border.all(color: palette.borderSubtle, width: 1.5),
              ),
              child: Text(
                'No quests completed on this date yet.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            for (var i = 0; i < completedTasks.length; i++) ...[
              if (i > 0) const SizedBox(height: AppConstants.spaceSm),
              Container(
                padding: const EdgeInsets.all(AppConstants.spaceSm),
                decoration: BoxDecoration(
                  color: palette.surfaceAlt,
                  border: Border.all(color: palette.borderSubtle, width: 1.5),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_box, size: 18, color: palette.vit),
                    const SizedBox(width: AppConstants.spaceSm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            completedTasks[i].taskTitle,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${DateFormat('HH:mm').format(completedTasks[i].completedAt)} • +${completedTasks[i].xpAwarded} ${completedTasks[i].statKey} XP • +${completedTasks[i].goldAwarded}G',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _ActivitiesCard extends StatelessWidget {
  const _ActivitiesCard({
    required this.activities,
    required this.controller,
    required this.onAdd,
    required this.onDelete,
  });

  final List<DiaryEntry> activities;
  final TextEditingController controller;
  final VoidCallback onAdd;
  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    return PixelCard(
      accentBarColor: palette.intStat,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const PixelSprite(PixelSpriteType.calendarChronicle, size: 20),
              const SizedBox(width: AppConstants.spaceSm),
              Text(
                'DAILY ACTIVITIES (${activities.length})',
                style: RpgTheme.pixelDisplay(
                  color: palette.intStat,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  onSubmitted: (_) => onAdd(),
                  decoration: const InputDecoration(
                    hintText: 'Log an activity (syncs to Calendar)...',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: AppConstants.spaceSm),
              PixelButton(label: 'LOG', onPressed: onAdd),
            ],
          ),
          if (activities.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spaceMd),
            for (final item in activities)
              Padding(
                padding: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spaceMd,
                    vertical: AppConstants.spaceSm,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surfaceAlt,
                    border: Border.all(color: palette.borderSubtle, width: 1.5),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.content,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${DateFormat('HH:mm').format(item.createdAt)} • ${item.deviceTag}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove activity',
                        onPressed: () => onDelete(item.id),
                        icon: Icon(
                          Icons.close,
                          size: 16,
                          color: palette.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ThreeGoodThingsCard extends StatelessWidget {
  const _ThreeGoodThingsCard({
    required this.goodThings,
    required this.bonusClaimed,
    required this.controller,
    required this.onAdd,
    required this.onDelete,
  });

  final List<DiaryEntry> goodThings;
  final bool bonusClaimed;
  final TextEditingController controller;
  final VoidCallback onAdd;
  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final count = goodThings.length;

    return PixelCard(
      accentBarColor: palette.wis,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const PixelSprite(PixelSpriteType.starCustom, size: 22),
              const SizedBox(width: AppConstants.spaceSm),
              Expanded(
                child: Text(
                  '3件好事 • THREE GOOD THINGS',
                  style: RpgTheme.pixelDisplay(
                    color: palette.wis,
                    fontSize: 12,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: bonusClaimed
                      ? palette.goldSurface
                      : palette.surfaceAlt,
                  border: Border.all(
                    color: bonusClaimed ? palette.gold : palette.borderSubtle,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  bonusClaimed
                      ? 'WIS BONUS CLAIMED'
                      : '+${RpgEngine.goodThingsDailyWisXp} WIS AT 3/3',
                  style: RpgTheme.pixelDisplay(
                    color: bonusClaimed ? palette.gold : palette.inkMuted,
                    fontSize: 9,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          PixelProgressBar(
            progress: (count / 3).clamp(0.0, 1.0),
            fillColor: palette.wis,
            trailingText: '${count.clamp(0, 3)} / 3 GOOD THINGS',
            height: 12,
            segments: 3,
          ),
          const SizedBox(height: AppConstants.spaceMd),

          for (var i = 0; i < goodThings.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppConstants.spaceSm),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spaceMd,
                  vertical: AppConstants.spaceSm,
                ),
                decoration: BoxDecoration(
                  color: palette.surfaceAlt,
                  border: Border.all(color: palette.wis, width: 1.5),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${i + 1}',
                      style: RpgTheme.pixelDisplay(
                        color: palette.wis,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: AppConstants.spaceSm),
                    Expanded(
                      child: Text(
                        goodThings[i].content,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove item',
                      onPressed: () => onDelete(goodThings[i].id),
                      icon: Icon(
                        Icons.close,
                        size: 16,
                        color: palette.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  onSubmitted: (_) => onAdd(),
                  decoration: const InputDecoration(
                    hintText: 'Write one good thing from today...',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: AppConstants.spaceSm),
              PixelButton(label: 'ADD', onPressed: onAdd),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyReviewCard extends StatelessWidget {
  const _DailyReviewCard({
    required this.reviews,
    required this.bonusClaimed,
    required this.selectedSection,
    required this.onSectionChanged,
    required this.controller,
    required this.onAdd,
    required this.onDelete,
  });

  final List<DiaryEntry> reviews;
  final bool bonusClaimed;
  final ReviewSection selectedSection;
  final ValueChanged<ReviewSection> onSectionChanged;
  final TextEditingController controller;
  final VoidCallback onAdd;
  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;

    return PixelCard(
      accentBarColor: palette.goldFill,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const PixelSprite(PixelSpriteType.bookDiary, size: 22),
              const SizedBox(width: AppConstants.spaceSm),
              Expanded(
                child: Text(
                  '复盘 • DAILY REVIEW',
                  style: RpgTheme.pixelDisplay(
                    color: palette.gold,
                    fontSize: 12,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: bonusClaimed
                      ? palette.goldSurface
                      : palette.surfaceAlt,
                  border: Border.all(
                    color: bonusClaimed ? palette.gold : palette.borderSubtle,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  bonusClaimed
                      ? 'WIS BONUS CLAIMED'
                      : '+${RpgEngine.dailyReviewWisXp} WIS XP',
                  style: RpgTheme.pixelDisplay(
                    color: bonusClaimed ? palette.gold : palette.inkMuted,
                    fontSize: 9,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),

          // Section Selector (Went Well / Improve / Tomorrow)
          Wrap(
            spacing: AppConstants.spaceSm,
            runSpacing: AppConstants.spaceSm,
            children: [
              for (final section in ReviewSection.values)
                InkWell(
                  onTap: () => onSectionChanged(section),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.spaceMd,
                      vertical: AppConstants.spaceSm,
                    ),
                    decoration: BoxDecoration(
                      color: selectedSection == section
                          ? palette.goldSurface
                          : palette.surfaceAlt,
                      border: Border.all(
                        color: selectedSection == section
                            ? palette.gold
                            : palette.borderSubtle,
                        width: AppConstants.pixelBorderWidth,
                      ),
                    ),
                    child: Text(
                      section.title,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: selectedSection == section
                            ? palette.gold
                            : palette.ink,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),

          TextField(
            controller: controller,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: selectedSection.title,
              hintText: switch (selectedSection) {
                ReviewSection.wentWell => 'What went well today?',
                ReviewSection.improve => 'What can be improved next time?',
                ReviewSection.tomorrow => 'Top focus for tomorrow...',
              },
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Align(
            alignment: Alignment.centerRight,
            child: PixelButton(
              label: 'APPEND 复盘 BLOCK',
              onPressed: onAdd,
            ),
          ),

          if (reviews.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spaceMd),
            Divider(color: palette.borderSubtle),
            const SizedBox(height: AppConstants.spaceSm),
            for (final block in reviews)
              Padding(
                padding: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                child: Container(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  decoration: BoxDecoration(
                    color: palette.surfaceAlt,
                    border: Border.all(color: palette.borderSubtle, width: 1.5),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (block.reviewSection ?? ReviewSection.wentWell)
                                  .title,
                              style: RpgTheme.pixelDisplay(
                                color: palette.gold,
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              block.content,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${DateFormat('HH:mm').format(block.createdAt)} • ${block.deviceTag}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete review block',
                        onPressed: () => onDelete(block.id),
                        icon: Icon(
                          Icons.close,
                          size: 16,
                          color: palette.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
