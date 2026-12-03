import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/rpg_engine/rpg_engine.dart';
import '../../../../core/theme/rpg_theme.dart';
import '../../../../core/widgets/pixel_button.dart';
import '../../../status/domain/status_models.dart';
import '../../domain/task_models.dart';

Future<void> showCreateTaskDialog(
  BuildContext context, {
  required List<RpgStat> availableStats,
  required List<LifeGoal> availableGoals,
  TaskType initialType = TaskType.daily,
  String? parentTaskId,
  String? parentTaskTitle,
  String? defaultGoalId,
  required Future<void> Function({
    required String title,
    required TaskType taskType,
    required int difficulty,
    required String statKey,
    String? goalId,
    String? parentTaskId,
    DateTime? dueDate,
  })
  onSave,
}) async {
  final formKey = GlobalKey<FormState>();
  final titleCtrl = TextEditingController();
  var selectedType = parentTaskId != null ? TaskType.oneOff : initialType;
  var difficulty = parentTaskId != null ? 2 : 2;
  var statKey = availableStats.isNotEmpty ? availableStats.first.key : 'INT';
  String? selectedGoalId = defaultGoalId;
  DateTime? dueDate;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          final palette = context.rpg;
          final reward = RpgEngine.taskRewardForDifficulty(difficulty);
          return Dialog(
            backgroundColor: palette.surface,
            shape: Border.all(
              color: palette.border,
              width: AppConstants.pixelBorderWidth,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppConstants.spaceLg),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        parentTaskId != null
                            ? 'ADD SUB-TASK'
                            : 'CREATE NEW QUEST',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      if (parentTaskTitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Parent: $parentTaskTitle',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: AppConstants.spaceLg),
                      TextFormField(
                        controller: titleCtrl,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: parentTaskId != null
                              ? 'Sub-task Step'
                              : 'Quest Title',
                          hintText: parentTaskId != null
                              ? 'e.g. Write 3 unit tests'
                              : 'e.g. 30m Reading Session',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter a quest title.'
                            : null,
                      ),
                      const SizedBox(height: AppConstants.spaceMd),

                      if (parentTaskId == null) ...[
                        Text(
                          'QUEST TYPE',
                          style: RpgTheme.pixelDisplay(
                            color: palette.inkMuted,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        Row(
                          children: [
                            for (final choice in const [
                              (TaskType.daily, 'DAILY'),
                              (TaskType.oneOff, 'ONE-OFF'),
                              (TaskType.big, 'BIG QUEST'),
                            ])
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: InkWell(
                                    onTap: () =>
                                        setState(() => selectedType = choice.$1),
                                    child: Container(
                                      height: 44,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: selectedType == choice.$1
                                            ? palette.goldSurface
                                            : palette.surfaceAlt,
                                        border: Border.all(
                                          color: selectedType == choice.$1
                                              ? palette.gold
                                              : palette.borderSubtle,
                                          width: AppConstants.pixelBorderWidth,
                                        ),
                                      ),
                                      child: Text(
                                        choice.$2,
                                        style: RpgTheme.pixelDisplay(
                                          color: selectedType == choice.$1
                                              ? palette.gold
                                              : palette.ink,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spaceMd),
                      ],

                      // Attribute & Difficulty
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: statKey,
                              decoration: const InputDecoration(
                                labelText: 'RPG Stat',
                              ),
                              items: [
                                for (final stat in availableStats)
                                  DropdownMenuItem(
                                    value: stat.key,
                                    child: Text('${stat.key} (${stat.label})'),
                                  ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => statKey = v);
                              },
                            ),
                          ),
                          const SizedBox(width: AppConstants.spaceMd),
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              initialValue: difficulty,
                              decoration: const InputDecoration(
                                labelText: 'Difficulty (1–5)',
                              ),
                              items: [
                                for (var d = 1; d <= 5; d++)
                                  DropdownMenuItem(
                                    value: d,
                                    child: Text('Tier $d'),
                                  ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => difficulty = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceSm),
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spaceSm),
                        decoration: BoxDecoration(
                          color: palette.goldSurface,
                          border: Border.all(
                            color: palette.borderSubtle,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          'Reward: +${reward.xp} $statKey XP • +${reward.gold} GOLD',
                          style: RpgTheme.pixelDisplay(
                            color: palette.gold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),

                      if (parentTaskId == null && availableGoals.isNotEmpty) ...[
                        DropdownButtonFormField<String?>(
                          initialValue: selectedGoalId,
                          decoration: const InputDecoration(
                            labelText: 'Link to Goal / Aim (optional)',
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('None'),
                            ),
                            for (final goal in availableGoals)
                              DropdownMenuItem<String?>(
                                value: goal.id,
                                child: Text(
                                  goal.title,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) => setState(() => selectedGoalId = v),
                        ),
                        const SizedBox(height: AppConstants.spaceMd),
                      ],

                      if (selectedType != TaskType.daily) ...[
                        InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate:
                                  dueDate ??
                                  DateTime.now().add(const Duration(days: 3)),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setState(() => dueDate = picked);
                            }
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Due Date (optional)',
                              suffixIcon: Icon(Icons.calendar_today, size: 18),
                            ),
                            child: Text(
                              dueDate != null
                                  ? DateFormat('yyyy-MM-dd').format(dueDate!)
                                  : 'No due date',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceLg),
                      ] else
                        const SizedBox(height: AppConstants.spaceSm),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          PixelButton(
                            label: 'CANCEL',
                            variant: PixelButtonVariant.ghost,
                            onPressed: () => Navigator.of(dialogContext).pop(),
                          ),
                          const SizedBox(width: AppConstants.spaceSm),
                          PixelButton(
                            label: 'CREATE',
                            onPressed: () async {
                              if (!(formKey.currentState?.validate() ?? false)) {
                                return;
                              }
                              await onSave(
                                title: titleCtrl.text.trim(),
                                taskType: selectedType,
                                difficulty: difficulty,
                                statKey: statKey,
                                goalId: selectedGoalId,
                                parentTaskId: parentTaskId,
                                dueDate: dueDate,
                              );
                              if (dialogContext.mounted) {
                                Navigator.of(dialogContext).pop();
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showSaveGoalDialog(
  BuildContext context, {
  LifeGoal? existing,
  required Future<void> Function({
    String? id,
    required String title,
    required String description,
    DateTime? targetDate,
    String colorHex,
  })
  onSave,
}) async {
  final formKey = GlobalKey<FormState>();
  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final descCtrl = TextEditingController(text: existing?.description ?? '');
  var targetDate = existing?.targetDate;
  var selectedColor = existing?.colorHex ?? '#266F45';

  const colorChoices = ['#266F45', '#1A6B70', '#285896', '#A83A2D', '#96620C'];

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          final palette = context.rpg;
          return Dialog(
            backgroundColor: palette.surface,
            shape: Border.all(
              color: palette.border,
              width: AppConstants.pixelBorderWidth,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppConstants.spaceLg),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        existing == null ? 'NEW LONG-TERM GOAL' : 'EDIT GOAL',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppConstants.spaceLg),
                      TextFormField(
                        controller: titleCtrl,
                        autofocus: true,
                        decoration: const InputDecoration(
                          labelText: 'Goal / Aim Title',
                          hintText: 'e.g. Run a 10K Marathon',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter a goal title.'
                            : null,
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      TextFormField(
                        controller: descCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Why this matters',
                          hintText: 'Describe your milestone aim...',
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate:
                                targetDate ??
                                DateTime.now().add(const Duration(days: 60)),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setState(() => targetDate = picked);
                          }
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Target Date (optional)',
                            suffixIcon: Icon(Icons.calendar_today, size: 18),
                          ),
                          child: Text(
                            targetDate != null
                                ? DateFormat('yyyy-MM-dd').format(targetDate!)
                                : 'No target date',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      Text(
                        'BANNER COLOR',
                        style: RpgTheme.pixelDisplay(
                          color: palette.inkMuted,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceSm),
                      Row(
                        children: [
                          for (final hex in colorChoices)
                            Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: InkWell(
                                onTap: () => setState(() => selectedColor = hex),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: parseHexColor(hex),
                                    border: Border.all(
                                      color: selectedColor == hex
                                          ? palette.ink
                                          : palette.borderSubtle,
                                      width: selectedColor == hex ? 3 : 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceLg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          PixelButton(
                            label: 'CANCEL',
                            variant: PixelButtonVariant.ghost,
                            onPressed: () => Navigator.of(dialogContext).pop(),
                          ),
                          const SizedBox(width: AppConstants.spaceSm),
                          PixelButton(
                            label: 'SAVE GOAL',
                            onPressed: () async {
                              if (!(formKey.currentState?.validate() ?? false)) {
                                return;
                              }
                              await onSave(
                                id: existing?.id,
                                title: titleCtrl.text.trim(),
                                description: descCtrl.text.trim(),
                                targetDate: targetDate,
                                colorHex: selectedColor,
                              );
                              if (dialogContext.mounted) {
                                Navigator.of(dialogContext).pop();
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showSaveRewardDialog(
  BuildContext context, {
  ShopReward? existing,
  required Future<void> Function({
    String? id,
    required String title,
    required int costGold,
    String iconId,
    String description,
  })
  onSave,
}) async {
  final formKey = GlobalKey<FormState>();
  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final costCtrl = TextEditingController(
    text: (existing?.costGold ?? 80).toString(),
  );
  final descCtrl = TextEditingController(text: existing?.description ?? '');
  var iconId = existing?.iconId ?? 'coin';

  const iconChoices = [
    ('coin', 'Gold'),
    ('potion', 'Treat'),
    ('sword', 'Game'),
    ('book', 'Book'),
    ('star', 'Special'),
  ];

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          final palette = context.rpg;
          return Dialog(
            backgroundColor: palette.surface,
            shape: Border.all(
              color: palette.border,
              width: AppConstants.pixelBorderWidth,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppConstants.spaceLg),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        existing == null ? 'ADD SHOP REWARD' : 'EDIT REWARD',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppConstants.spaceLg),
                      TextFormField(
                        controller: titleCtrl,
                        autofocus: true,
                        decoration: const InputDecoration(
                          labelText: 'Real-Life Reward',
                          hintText: 'e.g. Bubble Tea Treat',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter a reward title.'
                            : null,
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      TextFormField(
                        controller: costCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Gold Cost',
                          hintText: '80',
                        ),
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim());
                          if (n == null || n < 1 || n > 99999) {
                            return 'Enter a valid gold cost (>= 1).';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      TextFormField(
                        controller: descCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Notes (optional)',
                          hintText: 'Redeem guilt-free after completing quests!',
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final item in iconChoices)
                            InkWell(
                              onTap: () => setState(() => iconId = item.$1),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: iconId == item.$1
                                      ? palette.goldSurface
                                      : palette.surfaceAlt,
                                  border: Border.all(
                                    color: iconId == item.$1
                                        ? palette.gold
                                        : palette.borderSubtle,
                                    width: AppConstants.pixelBorderWidth,
                                  ),
                                ),
                                child: Text(
                                  item.$2,
                                  style: RpgTheme.pixelDisplay(
                                    color: iconId == item.$1
                                        ? palette.gold
                                        : palette.ink,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceLg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          PixelButton(
                            label: 'CANCEL',
                            variant: PixelButtonVariant.ghost,
                            onPressed: () => Navigator.of(dialogContext).pop(),
                          ),
                          const SizedBox(width: AppConstants.spaceSm),
                          PixelButton(
                            label: 'SAVE REWARD',
                            onPressed: () async {
                              if (!(formKey.currentState?.validate() ?? false)) {
                                return;
                              }
                              await onSave(
                                id: existing?.id,
                                title: titleCtrl.text.trim(),
                                costGold: int.parse(costCtrl.text.trim()),
                                iconId: iconId,
                                description: descCtrl.text.trim(),
                              );
                              if (dialogContext.mounted) {
                                Navigator.of(dialogContext).pop();
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Color parseHexColor(String hex) {
  final cleaned = hex.replaceFirst('#', '');
  final parsed = int.tryParse(
    cleaned.length == 6 ? 'FF$cleaned' : cleaned,
    radix: 16,
  );
  return Color(parsed ?? 0xFF266F45);
}
