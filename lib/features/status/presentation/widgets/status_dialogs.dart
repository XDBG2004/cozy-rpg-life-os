import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/rpg_engine/rpg_engine.dart';
import '../../../../core/theme/rpg_theme.dart';
import '../../../../core/widgets/pixel_button.dart';
import '../../../../core/widgets/pixel_sprites.dart';
import '../../domain/status_models.dart';

/// Shows the Character Sheet modal to edit display name, birthdate, pixel
/// avatar, height (cm), and target weight (kg).
Future<void> showEditProfileDialog(
  BuildContext context, {
  required AdventurerProfile profile,
  required Future<void> Function({
    String? displayName,
    DateTime? birthdate,
    String? avatarId,
    double? heightCm,
    double? targetWeightKg,
  })
  onSave,
}) async {
  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController(text: profile.displayName);
  final heightCtrl = TextEditingController(
    text: profile.heightCm?.toStringAsFixed(0) ?? '',
  );
  final targetCtrl = TextEditingController(
    text: profile.targetWeightKg?.toStringAsFixed(1) ?? '',
  );
  var selectedAvatar = profile.avatarId;
  var selectedBirthdate = profile.birthdate;

  const avatarChoices = [
    ('knight', 'Knight', PixelSpriteType.heroKnight),
    ('mage', 'Scholar', PixelSpriteType.heroMage),
    ('ranger', 'Ranger', PixelSpriteType.heroRanger),
    ('cat', 'Tavern Cat', PixelSpriteType.heroCat),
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
                        'EDIT CHARACTER SHEET',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppConstants.spaceLg),

                      // Selectable Pixel Avatars
                      Text(
                        'PIXEL AVATAR',
                        style: RpgTheme.pixelDisplay(
                          color: palette.inkMuted,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceSm),
                      Row(
                        children: [
                          for (final choice in avatarChoices)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Semantics(
                                  button: true,
                                  selected: selectedAvatar == choice.$1,
                                  label: '${choice.$2} avatar',
                                  child: InkWell(
                                    onTap: () => setState(
                                      () => selectedAvatar = choice.$1,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: AppConstants.spaceSm,
                                        horizontal: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selectedAvatar == choice.$1
                                            ? palette.goldSurface
                                            : palette.surfaceAlt,
                                        border: Border.all(
                                          color: selectedAvatar == choice.$1
                                              ? palette.gold
                                              : palette.borderSubtle,
                                          width: AppConstants.pixelBorderWidth,
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          PixelSprite(choice.$3, size: 32),
                                          const SizedBox(height: 4),
                                          Text(
                                            choice.$2,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(fontSize: 11),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceLg),

                      TextFormField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Adventurer Name',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Name cannot be empty.'
                            : null,
                      ),
                      const SizedBox(height: AppConstants.spaceMd),

                      // Birthdate Picker Row
                      Semantics(
                        button: true,
                        label: 'Select birthdate',
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: selectedBirthdate,
                              firstDate: DateTime(1920),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null) {
                              setState(() => selectedBirthdate = picked);
                            }
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Birthdate (for Age Status Bar)',
                              suffixIcon: Icon(Icons.calendar_today, size: 18),
                            ),
                            child: Text(
                              DateFormat('yyyy-MM-dd').format(selectedBirthdate),
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),

                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: heightCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Height (cm)',
                                hintText: '172',
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return null;
                                final numVal = double.tryParse(v.trim());
                                if (numVal == null ||
                                    numVal < 50 ||
                                    numVal > 260) {
                                  return '50–260 cm';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: AppConstants.spaceMd),
                          Expanded(
                            child: TextFormField(
                              controller: targetCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Target Weight (kg)',
                                hintText: '65.0',
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return null;
                                final numVal = double.tryParse(v.trim());
                                if (numVal == null ||
                                    numVal < 20 ||
                                    numVal > 300) {
                                  return '20–300 kg';
                                }
                                return null;
                              },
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
                            label: 'SAVE',
                            onPressed: () async {
                              if (!(formKey.currentState?.validate() ?? false)) {
                                return;
                              }
                              await onSave(
                                displayName: nameCtrl.text.trim(),
                                birthdate: selectedBirthdate,
                                avatarId: selectedAvatar,
                                heightCm: double.tryParse(heightCtrl.text.trim()),
                                targetWeightKg: double.tryParse(
                                  targetCtrl.text.trim(),
                                ),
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

/// Dialog to add a new custom RPG stat (e.g. `CHA` — Charisma) or rename an
/// existing stat's label & description.
Future<void> showUpsertStatDialog(
  BuildContext context, {
  RpgStat? existingStat,
  required Future<void> Function({
    required String statKey,
    required String label,
    String? description,
  })
  onSave,
}) async {
  final isEditing = existingStat != null;
  final formKey = GlobalKey<FormState>();
  final keyCtrl = TextEditingController(text: existingStat?.key ?? '');
  final labelCtrl = TextEditingController(text: existingStat?.label ?? '');
  final descCtrl = TextEditingController(text: existingStat?.description ?? '');

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final palette = dialogContext.rpg;
      return Dialog(
        backgroundColor: palette.surface,
        shape: Border.all(
          color: palette.border,
          width: AppConstants.pixelBorderWidth,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.spaceLg),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isEditing
                        ? 'RENAME STAT (${existingStat.key})'
                        : 'ADD CUSTOM RPG STAT',
                    style: Theme.of(dialogContext).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppConstants.spaceLg),
                  if (!isEditing) ...[
                    TextFormField(
                      controller: keyCtrl,
                      maxLength: 5,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Stat Code (2–5 letters)',
                        hintText: 'e.g. CHA',
                      ),
                      validator: (v) {
                        final clean = (v ?? '').trim().toUpperCase();
                        if (!RegExp(r'^[A-Z]{2,5}$').hasMatch(clean)) {
                          return 'Use 2–5 uppercase letters (e.g. CHA).';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                  ],
                  TextFormField(
                    controller: labelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Display Name',
                      hintText: 'e.g. Charisma',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter a display name.'
                        : null,
                  ),
                  const SizedBox(height: AppConstants.spaceMd),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'What earns this stat?',
                      hintText: 'e.g. Social habits, speaking, networking',
                    ),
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
                        label: isEditing ? 'UPDATE' : 'CREATE',
                        onPressed: () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          await onSave(
                            statKey: isEditing
                                ? existingStat.key
                                : keyCtrl.text.trim().toUpperCase(),
                            label: labelCtrl.text.trim(),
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
}

/// Quick daily Mood / Energy / Sleep check-in modal right from the Status card.
Future<void> showQuickMoodDialog(
  BuildContext context, {
  DailyMoodSnapshot? current,
  required Future<void> Function({
    int? mood,
    int? energy,
    double? sleepHours,
  })
  onSave,
}) async {
  var selectedMood = current?.mood ?? 4;
  var selectedEnergy = current?.energy ?? 4;
  final sleepCtrl = TextEditingController(
    text: current?.sleepHours?.toStringAsFixed(1) ?? '7.5',
  );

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
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppConstants.spaceLg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'DAILY MOOD CHECK-IN',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppConstants.spaceLg),
                    _LevelSelectorRow(
                      label: 'MOOD (1–5)',
                      selected: selectedMood,
                      activeColor: palette.wis,
                      onChanged: (v) => setState(() => selectedMood = v),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                    _LevelSelectorRow(
                      label: 'ENERGY (1–5)',
                      selected: selectedEnergy,
                      activeColor: palette.goldFill,
                      onChanged: (v) => setState(() => selectedEnergy = v),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                    TextField(
                      controller: sleepCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Sleep Hours',
                        hintText: '7.5',
                      ),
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
                          label: 'SAVE CHECK-IN',
                          onPressed: () async {
                            await onSave(
                              mood: selectedMood,
                              energy: selectedEnergy,
                              sleepHours: double.tryParse(
                                sleepCtrl.text.trim(),
                              ),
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
          );
        },
      );
    },
  );
}

/// Quick Weight Log modal that recalculates BMI & atomically awards VIT XP.
Future<bool> showQuickWeightDialog(
  BuildContext context, {
  double? lastWeightKg,
  required Future<void> Function({
    required double weightKg,
    double? bodyFatPct,
  })
  onSave,
}) async {
  final formKey = GlobalKey<FormState>();
  final weightCtrl = TextEditingController(
    text: lastWeightKg?.toStringAsFixed(1) ?? '',
  );
  final fatCtrl = TextEditingController();
  var saved = false;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final palette = dialogContext.rpg;
      return Dialog(
        backgroundColor: palette.surface,
        shape: Border.all(
          color: palette.border,
          width: AppConstants.pixelBorderWidth,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.spaceLg),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'LOG WEIGHT',
                    style: Theme.of(dialogContext).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Recalculates your live BMI and awards +${RpgEngine.weightLogVitXp} VIT XP & +${RpgEngine.weightLogGold} Gold.',
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppConstants.spaceLg),
                  TextFormField(
                    controller: weightCtrl,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Weight (kg)',
                      hintText: '66.0',
                    ),
                    validator: (v) {
                      final parsed = double.tryParse((v ?? '').trim());
                      if (parsed == null || parsed < 20 || parsed > 300) {
                        return 'Enter a valid weight between 20 and 300 kg.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppConstants.spaceMd),
                  TextFormField(
                    controller: fatCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Body Fat % (optional)',
                      hintText: '18.5',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final parsed = double.tryParse(v.trim());
                      if (parsed == null || parsed < 3 || parsed > 70) {
                        return 'Enter a valid percentage (3–70%).';
                      }
                      return null;
                    },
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
                        label: 'LOG (+${RpgEngine.weightLogVitXp} VIT)',
                        onPressed: () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          await onSave(
                            weightKg: double.parse(weightCtrl.text.trim()),
                            bodyFatPct: double.tryParse(fatCtrl.text.trim()),
                          );
                          saved = true;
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

  return saved;
}

class _LevelSelectorRow extends StatelessWidget {
  const _LevelSelectorRow({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onChanged,
  });

  final String label;
  final int selected;
  final Color activeColor;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: RpgTheme.pixelDisplay(
            color: palette.inkMuted,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: AppConstants.spaceSm),
        Row(
          children: List.generate(5, (idx) {
            final score = idx + 1;
            final isSelected = selected == score;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: idx == 4 ? 0 : 6),
                child: Semantics(
                  button: true,
                  selected: isSelected,
                  label: '$label $score',
                  child: InkWell(
                    onTap: () => onChanged(score),
                    child: Container(
                      height: AppConstants.minTouchTarget,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? activeColor : palette.surfaceAlt,
                        border: Border.all(
                          color: isSelected
                              ? palette.border
                              : palette.borderSubtle,
                          width: AppConstants.pixelBorderWidth,
                        ),
                      ),
                      child: Text(
                        '$score',
                        style: RpgTheme.pixelDisplay(
                          color: isSelected ? palette.onAccent : palette.ink,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
