import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/rpg_palette.dart';
import '../../../core/theme/rpg_theme.dart';
import '../../../core/widgets/pixel_button.dart';
import '../../../core/widgets/pixel_card.dart';
import '../../../core/widgets/pixel_progress_bar.dart';
import '../../../core/widgets/pixel_sprites.dart';
import '../../status/domain/status_models.dart';
import '../../status/presentation/status_providers.dart';
import '../domain/task_models.dart';
import 'tasks_providers.dart';
import 'widgets/tasks_dialogs.dart';

/// Milestone 3 — Quest Board & Bonus Reward Shop:
/// - Daily Tasks (1-tap complete + streak flame) & One-Off Quests
/// - Big Tasks with expandable bite-sized Sub-tasks & progress bar
/// - Long-Term Goals / Aims with linked task completion progress
/// - Bonus Reward Shop (custom real-life rewards, Gold redemption & history)
class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  int _selectedTab = 0; // 0: Daily, 1: Big Quests, 2: Goals, 3: Reward Shop
  final Set<String> _expandedBigTaskIds = <String>{'task_big_release'};

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final tasks = ref.watch(tasksStreamProvider).value ?? const [];
    final goals = ref.watch(goalsStreamProvider).value ?? const [];
    final rewards = ref.watch(rewardsStreamProvider).value ?? const [];
    final redemptions = ref.watch(redemptionsStreamProvider).value ?? const [];
    final stats = ref.watch(statsStreamProvider).value ?? RpgStat.defaults;
    final profile = ref.watch(profileStreamProvider).value;
    final currentGold = profile?.gold ?? 0;
    final todayKey = todayDateKey();
    final actions = ref.read(tasksActionsProvider);

    const tabs = [
      ('DAILY', PixelSpriteType.swordTasks),
      ('BIG QUESTS', PixelSpriteType.axeStr),
      ('GOALS', PixelSpriteType.shieldStatus),
      ('REWARD SHOP', PixelSpriteType.coinGold),
    ];

    Future<void> handleCompleteTask(RpgTask task) async {
      final log = await actions.completeTask(task);
      if (log != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Quest complete! +${log.xpAwarded} ${log.statKey} XP • +${log.goldAwarded} GOLD (Logged to Diary)',
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Cozy Pixel Segmented Tab Strip
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spaceLg,
            AppConstants.spaceMd,
            AppConstants.spaceLg,
            AppConstants.spaceSm,
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  Padding(
                    padding: EdgeInsets.only(
                      right: i == tabs.length - 1 ? 0 : AppConstants.spaceSm,
                    ),
                    child: Semantics(
                      button: true,
                      selected: _selectedTab == i,
                      label: tabs[i].$1,
                      child: InkWell(
                        onTap: () => setState(() => _selectedTab = i),
                        child: Container(
                          constraints: const BoxConstraints(
                            minHeight: AppConstants.minTouchTarget,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.spaceMd,
                            vertical: AppConstants.spaceSm,
                          ),
                          decoration: BoxDecoration(
                            color: _selectedTab == i
                                ? palette.goldSurface
                                : palette.surface,
                            border: Border.all(
                              color: _selectedTab == i
                                  ? palette.gold
                                  : palette.border,
                              width: AppConstants.pixelBorderWidth,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PixelSprite(
                                tabs[i].$2,
                                size: AppConstants.iconSm,
                              ),
                              const SizedBox(width: AppConstants.spaceSm),
                              Text(
                                tabs[i].$1,
                                style: RpgTheme.pixelDisplay(
                                  color: _selectedTab == i
                                      ? palette.gold
                                      : palette.ink,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Active Tab Content
        Expanded(
          child: switch (_selectedTab) {
            0 => _DailyAndOneOffTab(
              tasks: tasks,
              todayKey: todayKey,
              onComplete: handleCompleteTask,
              onDelete: actions.deleteTask,
              onCreateTask: (type) => showCreateTaskDialog(
                context,
                availableStats: stats,
                availableGoals: goals,
                initialType: type,
                onSave: actions.createTask,
              ),
            ),
            1 => _BigQuestsTab(
              tasks: tasks,
              todayKey: todayKey,
              expandedIds: _expandedBigTaskIds,
              onToggleExpand: (id) => setState(() {
                if (!_expandedBigTaskIds.remove(id)) {
                  _expandedBigTaskIds.add(id);
                }
              }),
              onComplete: handleCompleteTask,
              onDelete: actions.deleteTask,
              onCreateBigTask: () => showCreateTaskDialog(
                context,
                availableStats: stats,
                availableGoals: goals,
                initialType: TaskType.big,
                onSave: actions.createTask,
              ),
              onAddSubTask: (parent) => showCreateTaskDialog(
                context,
                availableStats: stats,
                availableGoals: goals,
                parentTaskId: parent.id,
                parentTaskTitle: parent.title,
                defaultGoalId: parent.goalId,
                onSave: actions.createTask,
              ),
            ),
            2 => _GoalsTab(
              goals: goals,
              tasks: tasks,
              todayKey: todayKey,
              onNewGoal: () => showSaveGoalDialog(
                context,
                onSave: actions.saveGoal,
              ),
              onEditGoal: (g) => showSaveGoalDialog(
                context,
                existing: g,
                onSave: actions.saveGoal,
              ),
              onDeleteGoal: actions.deleteGoal,
            ),
            _ => _RewardShopTab(
              currentGold: currentGold,
              rewards: rewards,
              redemptions: redemptions,
              onAddReward: () => showSaveRewardDialog(
                context,
                onSave: actions.saveReward,
              ),
              onDeleteReward: actions.deleteReward,
              onRedeem: (reward) async {
                final receipt = await actions.redeemReward(reward);
                if (!context.mounted) return;
                if (receipt != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Redeemed "${receipt.rewardTitle}" for ${receipt.costGold}G! Enjoy your reward.',
                      ),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Not enough Gold yet — complete quests!'),
                    ),
                  );
                }
              },
            ),
          },
        ),
      ],
    );
  }
}

class _DailyAndOneOffTab extends StatelessWidget {
  const _DailyAndOneOffTab({
    required this.tasks,
    required this.todayKey,
    required this.onComplete,
    required this.onDelete,
    required this.onCreateTask,
  });

  final List<RpgTask> tasks;
  final String todayKey;
  final ValueChanged<RpgTask> onComplete;
  final ValueChanged<String> onDelete;
  final ValueChanged<TaskType> onCreateTask;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final dailies = tasks
        .where((t) => t.taskType == TaskType.daily && !t.isSubTask)
        .toList();
    final oneOffs = tasks
        .where((t) => t.taskType == TaskType.oneOff && !t.isSubTask)
        .toList();
    final doneDailyCount = dailies.where((t) => t.isCompletedOn(todayKey)).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spaceLg,
        AppConstants.spaceSm,
        AppConstants.spaceLg,
        80,
      ),
      children: [
        // Daily Header & Progress
        PixelCard(
          accentBarColor: palette.goldFill,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DAILY HABITS & QUESTS',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$doneDailyCount of ${dailies.length} daily quests completed today',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  PixelButton(
                    label: 'NEW QUEST',
                    leading: PixelSprite(
                      PixelSpriteType.plusPixel,
                      size: AppConstants.iconSm,
                      primaryColor: palette.onAccent,
                    ),
                    onPressed: () => onCreateTask(TaskType.daily),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceMd),
              PixelProgressBar(
                progress: dailies.isEmpty ? 0 : doneDailyCount / dailies.length,
                fillColor: palette.goldFill,
                trailingText: '$doneDailyCount / ${dailies.length}',
                height: 12,
                segments: dailies.isEmpty ? 5 : dailies.length.clamp(1, 10),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spaceLg),

        Text(
          'DAILY TASKS (${dailies.length})',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: AppConstants.spaceSm),
        if (dailies.isEmpty)
          PixelCard(
            child: Text(
              'No daily tasks yet. Tap "NEW QUEST" to start building your streak!',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          for (final task in dailies)
            Padding(
              padding: const EdgeInsets.only(bottom: AppConstants.spaceSm),
              child: _TaskRowCard(
                task: task,
                done: task.isCompletedOn(todayKey),
                onComplete: () => onComplete(task),
                onDelete: () => onDelete(task.id),
              ),
            ),

        const SizedBox(height: AppConstants.spaceLg),
        Row(
          children: [
            Expanded(
              child: Text(
                'ONE-OFF TASKS (${oneOffs.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            PixelButton(
              label: 'ADD ONE-OFF',
              variant: PixelButtonVariant.secondary,
              onPressed: () => onCreateTask(TaskType.oneOff),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceSm),
        if (oneOffs.isEmpty)
          PixelCard(
            child: Text(
              'No one-off tasks queued.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          for (final task in oneOffs)
            Padding(
              padding: const EdgeInsets.only(bottom: AppConstants.spaceSm),
              child: _TaskRowCard(
                task: task,
                done: task.isCompletedOn(todayKey),
                onComplete: () => onComplete(task),
                onDelete: () => onDelete(task.id),
              ),
            ),
      ],
    );
  }
}

class _BigQuestsTab extends StatelessWidget {
  const _BigQuestsTab({
    required this.tasks,
    required this.todayKey,
    required this.expandedIds,
    required this.onToggleExpand,
    required this.onComplete,
    required this.onDelete,
    required this.onCreateBigTask,
    required this.onAddSubTask,
  });

  final List<RpgTask> tasks;
  final String todayKey;
  final Set<String> expandedIds;
  final ValueChanged<String> onToggleExpand;
  final ValueChanged<RpgTask> onComplete;
  final ValueChanged<String> onDelete;
  final VoidCallback onCreateBigTask;
  final ValueChanged<RpgTask> onAddSubTask;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final bigTasks = tasks
        .where((t) => t.taskType == TaskType.big && !t.isSubTask)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spaceLg,
        AppConstants.spaceSm,
        AppConstants.spaceLg,
        80,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'BIG QUESTS & SUB-TASKS (${bigTasks.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            PixelButton(
              label: 'NEW BIG QUEST',
              leading: PixelSprite(
                PixelSpriteType.plusPixel,
                size: AppConstants.iconSm,
                primaryColor: palette.onAccent,
              ),
              onPressed: onCreateBigTask,
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceMd),
        if (bigTasks.isEmpty)
          PixelCard(
            child: Text(
              'Break daunting projects into bite-sized Sub-tasks. Tap "NEW BIG QUEST" to begin.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          for (final big in bigTasks)
            Builder(
              builder: (context) {
                final subTasks = tasks
                    .where((t) => t.parentTaskId == big.id)
                    .toList();
                final doneSubs = subTasks.where((s) => s.isCompleted).length;
                final expanded = expandedIds.contains(big.id);
                final progress = subTasks.isEmpty
                    ? (big.isCompleted ? 1.0 : 0.0)
                    : doneSubs / subTasks.length;

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppConstants.spaceMd),
                  child: PixelCard(
                    accentBarColor: _statColor(big.statKey, palette),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => onToggleExpand(big.id),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          big.title,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                decoration: big.isCompleted
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                              ),
                                        ),
                                        _StatChip(statKey: big.statKey),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '+${big.xpReward} XP • +${big.goldReward}G${big.dueDate != null ? ' • Due ${DateFormat('MMM d').format(big.dueDate!)}' : ''}',
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: expanded
                                  ? 'Collapse sub-tasks'
                                  : 'Expand sub-tasks',
                              onPressed: () => onToggleExpand(big.id),
                              icon: Icon(
                                expanded
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                                color: palette.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spaceMd),
                        PixelProgressBar(
                          progress: progress,
                          fillColor: _statColor(big.statKey, palette),
                          label: 'SUB-TASK PROGRESS',
                          trailingText: subTasks.isEmpty
                              ? (big.isCompleted ? 'DONE' : '0 STEPS')
                              : '$doneSubs / ${subTasks.length} STEPS',
                          height: 12,
                          segments: subTasks.isEmpty
                              ? 4
                              : subTasks.length.clamp(1, 10),
                        ),
                        if (expanded) ...[
                          const SizedBox(height: AppConstants.spaceMd),
                          for (final sub in subTasks)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppConstants.spaceSm,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppConstants.spaceMd,
                                  vertical: AppConstants.spaceSm,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.surfaceAlt,
                                  border: Border.all(
                                    color: sub.isCompleted
                                        ? palette.vit
                                        : palette.borderSubtle,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    _PixelCheckButton(
                                      checked: sub.isCompleted,
                                      onTap: sub.isCompleted
                                          ? null
                                          : () => onComplete(sub),
                                      label: 'Complete ${sub.title}',
                                    ),
                                    const SizedBox(width: AppConstants.spaceMd),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            sub.title,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium
                                                ?.copyWith(
                                                  decoration: sub.isCompleted
                                                      ? TextDecoration
                                                          .lineThrough
                                                      : null,
                                                  color: sub.isCompleted
                                                      ? palette.inkMuted
                                                      : palette.ink,
                                                ),
                                          ),
                                          Text(
                                            '+${sub.xpReward} ${sub.statKey} XP • +${sub.goldReward}G',
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Delete sub-task',
                                      onPressed: () => onDelete(sub.id),
                                      icon: Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                        color: palette.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: AppConstants.spaceSm),
                          Wrap(
                            spacing: AppConstants.spaceSm,
                            runSpacing: AppConstants.spaceSm,
                            children: [
                              PixelButton(
                                label: 'ADD SUB-TASK',
                                variant: PixelButtonVariant.secondary,
                                onPressed: () => onAddSubTask(big),
                              ),
                              if (!big.isCompleted)
                                PixelButton(
                                  label: 'COMPLETE BIG QUEST',
                                  onPressed: () => onComplete(big),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
      ],
    );
  }
}

class _GoalsTab extends StatelessWidget {
  const _GoalsTab({
    required this.goals,
    required this.tasks,
    required this.todayKey,
    required this.onNewGoal,
    required this.onEditGoal,
    required this.onDeleteGoal,
  });

  final List<LifeGoal> goals;
  final List<RpgTask> tasks;
  final String todayKey;
  final VoidCallback onNewGoal;
  final ValueChanged<LifeGoal> onEditGoal;
  final ValueChanged<String> onDeleteGoal;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spaceLg,
        AppConstants.spaceSm,
        AppConstants.spaceLg,
        80,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'LONG-TERM GOALS & AIMS (${goals.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            PixelButton(
              label: 'NEW GOAL',
              leading: PixelSprite(
                PixelSpriteType.plusPixel,
                size: AppConstants.iconSm,
                primaryColor: palette.onAccent,
              ),
              onPressed: onNewGoal,
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceMd),
        if (goals.isEmpty)
          PixelCard(
            child: Text(
              'Define long-term life goals and link quests to track real progress.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          for (final goal in goals)
            Builder(
              builder: (context) {
                final linked = tasks.where((t) => t.goalId == goal.id).toList();
                final doneCount = linked
                    .where((t) => t.isCompletedOn(todayKey))
                    .length;
                final progress = linked.isEmpty
                    ? (goal.status == GoalStatus.completed ? 1.0 : 0.0)
                    : doneCount / linked.length;
                final bannerColor = parseHexColor(goal.colorHex);

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppConstants.spaceMd),
                  child: PixelCard(
                    accentBarColor: bannerColor,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    goal.title,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  if (goal.description.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      goal.description,
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit goal',
                              onPressed: () => onEditGoal(goal),
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 18,
                                color: palette.inkMuted,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Archive goal',
                              onPressed: () => onDeleteGoal(goal.id),
                              icon: Icon(
                                Icons.delete_outline,
                                size: 18,
                                color: palette.inkMuted,
                              ),
                            ),
                          ],
                        ),
                        if (goal.targetDate != null) ...[
                          const SizedBox(height: AppConstants.spaceSm),
                          Text(
                            'Target: ${DateFormat('MMM d, yyyy').format(goal.targetDate!)}',
                            style: RpgTheme.pixelDisplay(
                              color: bannerColor,
                              fontSize: 10,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppConstants.spaceMd),
                        PixelProgressBar(
                          progress: progress,
                          fillColor: bannerColor,
                          label: 'LINKED QUEST PROGRESS',
                          trailingText: linked.isEmpty
                              ? '0 LINKED QUESTS'
                              : '$doneCount / ${linked.length} COMPLETE',
                          height: 12,
                          segments: linked.isEmpty
                              ? 5
                              : linked.length.clamp(1, 10),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      ],
    );
  }
}

class _RewardShopTab extends StatelessWidget {
  const _RewardShopTab({
    required this.currentGold,
    required this.rewards,
    required this.redemptions,
    required this.onAddReward,
    required this.onDeleteReward,
    required this.onRedeem,
  });

  final int currentGold;
  final List<ShopReward> rewards;
  final List<RewardRedemption> redemptions;
  final VoidCallback onAddReward;
  final ValueChanged<String> onDeleteReward;
  final ValueChanged<ShopReward> onRedeem;

  PixelSpriteType _spriteForIconId(String iconId) {
    return switch (iconId) {
      'potion' => PixelSpriteType.potionHealth,
      'sword' => PixelSpriteType.swordTasks,
      'book' => PixelSpriteType.bookDiary,
      'star' => PixelSpriteType.starCustom,
      _ => PixelSpriteType.coinGold,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spaceLg,
        AppConstants.spaceSm,
        AppConstants.spaceLg,
        80,
      ),
      children: [
        // Gold Pouch Header Card
        PixelCard(
          accentBarColor: palette.goldFill,
          child: Row(
            children: [
              const PixelSprite(PixelSpriteType.coinGold, size: 32),
              const SizedBox(width: AppConstants.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$currentGold GOLD AVAILABLE',
                      style: RpgTheme.pixelDisplay(
                        color: palette.gold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Spend earned quest Gold on guilt-free real-life rewards.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              PixelButton(
                label: 'ADD REWARD',
                leading: PixelSprite(
                  PixelSpriteType.plusPixel,
                  size: AppConstants.iconSm,
                  primaryColor: palette.onAccent,
                ),
                onPressed: onAddReward,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spaceLg),

        Text(
          'BONUS REWARD SHOP (${rewards.length})',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: AppConstants.spaceMd),

        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 680 ? 2 : 1;
            const gap = AppConstants.spaceMd;
            final cardW = (constraints.maxWidth - (gap * (cols - 1))) / cols;

            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final reward in rewards)
                  SizedBox(
                    width: cardW,
                    child: PixelCard(
                      accentBarColor: palette.goldFill,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: palette.goldSurface,
                                  border: Border.all(
                                    color: palette.border,
                                    width: 1.5,
                                  ),
                                ),
                                child: PixelSprite(
                                  _spriteForIconId(reward.iconId),
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: AppConstants.spaceMd),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      reward.title,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    SizedBox(
                                      height: 36,
                                      child: Text(
                                        reward.description.isNotEmpty
                                            ? reward.description
                                            : 'Custom real-life reward',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove reward',
                                onPressed: () => onDeleteReward(reward.id),
                                icon: Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: palette.inkMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppConstants.spaceMd),
                          PixelButton(
                            label: currentGold >= reward.costGold
                                ? 'REDEEM (${reward.costGold}G)'
                                : 'NEED ${reward.costGold}G',
                            variant: currentGold >= reward.costGold
                                ? PixelButtonVariant.primary
                                : PixelButtonVariant.secondary,
                            expand: true,
                            onPressed: currentGold >= reward.costGold
                                ? () => onRedeem(reward)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppConstants.spaceXl),

        Text(
          'REDEMPTION HISTORY (${redemptions.length})',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: AppConstants.spaceSm),
        if (redemptions.isEmpty)
          PixelCard(
            child: Text(
              'No rewards redeemed yet.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          )
        else
          PixelCard(
            padding: const EdgeInsets.all(AppConstants.spaceMd),
            child: Column(
              children: [
                for (var i = 0; i < redemptions.length; i++) ...[
                  if (i > 0) Divider(color: palette.borderSubtle, height: 16),
                  Row(
                    children: [
                      const PixelSprite(PixelSpriteType.coinGold, size: 16),
                      const SizedBox(width: AppConstants.spaceSm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              redemptions[i].rewardTitle,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              DateFormat('MMM d, yyyy • HH:mm').format(
                                redemptions[i].redeemedAt,
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '-${redemptions[i].costGold}G',
                        style: RpgTheme.pixelDisplay(
                          color: palette.str,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _TaskRowCard extends StatelessWidget {
  const _TaskRowCard({
    required this.task,
    required this.done,
    required this.onComplete,
    required this.onDelete,
  });

  final RpgTask task;
  final bool done;
  final VoidCallback onComplete;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final statColor = _statColor(task.statKey, palette);

    return PixelCard(
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      borderColor: done ? palette.vit : palette.border,
      child: Row(
        children: [
          _PixelCheckButton(
            checked: done,
            onTap: done ? null : onComplete,
            label: 'Complete ${task.title}',
          ),
          const SizedBox(width: AppConstants.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                    decoration: done ? TextDecoration.lineThrough : null,
                    color: done ? palette.inkMuted : palette.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _StatChip(statKey: task.statKey),
                    Text(
                      '+${task.xpReward} XP • +${task.goldReward}G',
                      style: RpgTheme.pixelDisplay(
                        color: statColor,
                        fontSize: 10,
                      ),
                    ),
                    if (task.taskType == TaskType.daily && task.streakCount > 0)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const PixelSprite(
                            PixelSpriteType.flameStreak,
                            size: 14,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${task.streakCount}d',
                            style: RpgTheme.pixelDisplay(
                              color: palette.str,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Delete task',
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline,
              size: 18,
              color: palette.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PixelCheckButton extends StatelessWidget {
  const _PixelCheckButton({
    required this.checked,
    required this.onTap,
    required this.label,
  });

  final bool checked;
  final VoidCallback? onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    return Semantics(
      button: true,
      checked: checked,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: AppConstants.minTouchTarget,
          height: AppConstants.minTouchTarget,
          alignment: Alignment.center,
          child: Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: checked ? palette.vit : palette.surfaceAlt,
              border: Border.all(
                color: checked ? palette.border : palette.border,
                width: AppConstants.pixelBorderWidth,
              ),
            ),
            child: checked
                ? Icon(Icons.check, size: 18, color: palette.onAccent)
                : null,
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.statKey});

  final String statKey;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final color = _statColor(statKey, palette);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        statKey,
        style: RpgTheme.pixelDisplay(color: color, fontSize: 9),
      ),
    );
  }
}

Color _statColor(String key, RpgPalette palette) {
  return switch (key.toUpperCase()) {
    'VIT' => palette.vit,
    'WIS' => palette.wis,
    'INT' => palette.intStat,
    'STR' => palette.str,
    _ => palette.gold,
  };
}
