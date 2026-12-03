import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/rpg_engine/rpg_engine.dart';
import '../../../core/theme/rpg_theme.dart';
import '../../../core/widgets/pixel_button.dart';
import '../../../core/widgets/pixel_card.dart';
import '../../../core/widgets/pixel_sprites.dart';
import '../../status/domain/status_models.dart';
import '../../status/presentation/status_providers.dart';
import '../../status/presentation/widgets/status_dialogs.dart';
import '../domain/health_models.dart';
import 'health_providers.dart';

/// Milestone 5 — Health Hub with 4 Tabs:
/// 1. Vaccine Record (auto-creating Calendar booster events + reminders)
/// 2. Health Record (medical notes + Google Drive attachment slot)
/// 3. Body Status (Height / Target Weight / Latest Weight / auto-BMI spectrum)
/// 4. Weight Tracking Chart (`fl_chart` line chart + target weight reference)
class HealthScreen extends ConsumerStatefulWidget {
  const HealthScreen({super.key});

  @override
  ConsumerState<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends ConsumerState<HealthScreen> {
  int _selectedTab = 0; // 0: Vaccines, 1: Records, 2: Body/BMI, 3: Weight Chart
  String _selectedRecordCategory = 'All';

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final vaccines = ref.watch(vaccinesStreamProvider).value ?? const [];
    final records = ref.watch(healthRecordsStreamProvider).value ?? const [];
    final weightLogs = ref.watch(weightLogsStreamProvider).value ?? const [];
    final profile = ref.watch(profileStreamProvider).value;
    final healthActions = ref.read(healthActionsProvider);
    final statusActions = ref.read(statusActionsProvider);

    const tabs = [
      ('VACCINES', PixelSpriteType.potionHealth),
      ('RECORDS', PixelSpriteType.scrollWis),
      ('BODY & BMI', PixelSpriteType.heartVit),
      ('WEIGHT CHART', PixelSpriteType.scaleWeight),
    ];

    Future<void> openLogWeight() async {
      final saved = await showQuickWeightDialog(
        context,
        lastWeightKg: weightLogs.isNotEmpty ? weightLogs.first.weightKg : null,
        onSave: ({required weightKg, bodyFatPct}) => healthActions.logWeight(
          weightKg: weightKg,
          bodyFatPct: bodyFatPct,
        ),
      );
      if (saved && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Weight logged! +${RpgEngine.weightLogVitXp} VIT XP • +${RpgEngine.weightLogGold} GOLD — BMI & chart updated.',
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tab Selector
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
                                ? palette.vit
                                : palette.border,
                            width: AppConstants.pixelBorderWidth,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PixelSprite(tabs[i].$2, size: AppConstants.iconSm),
                            const SizedBox(width: AppConstants.spaceSm),
                            Text(
                              tabs[i].$1,
                              style: RpgTheme.pixelDisplay(
                                color: _selectedTab == i
                                    ? palette.vit
                                    : palette.ink,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        Expanded(
          child: switch (_selectedTab) {
            0 => _VaccinesTab(
              vaccines: vaccines,
              onAdd: () => _showVaccineDialog(
                context,
                onSave:
                    ({
                      required vaccineName,
                      required doseNumber,
                      required dateTaken,
                      nextDueDate,
                      required clinicNotes,
                      driveFileId,
                    }) async {
                      await healthActions.saveVaccine(
                        vaccineName: vaccineName,
                        doseNumber: doseNumber,
                        dateTaken: dateTaken,
                        nextDueDate: nextDueDate,
                        clinicNotes: clinicNotes,
                        driveFileId: driveFileId,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              nextDueDate != null
                                  ? 'Vaccine saved & booster synced to Calendar!'
                                  : 'Vaccine record saved.',
                            ),
                          ),
                        );
                      }
                    },
                onAttachMockFile: (fileName) =>
                    healthActions.attachPlaceholderFile(
                      fileName: fileName,
                      category: 'vaccine',
                    ),
              ),
              onDelete: healthActions.deleteVaccine,
            ),
            1 => _HealthRecordsTab(
              records: records,
              selectedCategory: _selectedRecordCategory,
              onSelectCategory: (c) =>
                  setState(() => _selectedRecordCategory = c),
              onAdd: () => _showHealthRecordDialog(
                context,
                onSave:
                    ({
                      required title,
                      required category,
                      required recordDate,
                      required notes,
                      driveFileId,
                    }) => healthActions.saveHealthRecord(
                      title: title,
                      category: category,
                      recordDate: recordDate,
                      notes: notes,
                      driveFileId: driveFileId,
                    ),
                onAttachMockFile: (fileName) =>
                    healthActions.attachPlaceholderFile(
                      fileName: fileName,
                      category: 'health_record',
                    ),
              ),
              onDelete: healthActions.deleteHealthRecord,
            ),
            2 => _BodyStatusTab(
              profile: profile,
              latestWeight: weightLogs.isNotEmpty ? weightLogs.first : null,
              onLogWeight: openLogWeight,
              onEditBodyMetrics: profile == null
                  ? null
                  : () => showEditProfileDialog(
                      context,
                      profile: profile,
                      onSave: statusActions.updateProfile,
                    ),
            ),
            _ => _WeightChartTab(
              weightLogs: weightLogs,
              targetWeightKg: profile?.targetWeightKg,
              onLogWeight: openLogWeight,
            ),
          },
        ),
      ],
    );
  }
}

class _VaccinesTab extends StatelessWidget {
  const _VaccinesTab({
    required this.vaccines,
    required this.onAdd,
    required this.onDelete,
  });

  final List<VaccineRecord> vaccines;
  final VoidCallback onAdd;
  final ValueChanged<String> onDelete;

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
                'VACCINE RECORDS (${vaccines.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            PixelButton(
              label: 'ADD VACCINE',
              leading: PixelSprite(
                PixelSpriteType.plusPixel,
                size: AppConstants.iconSm,
                primaryColor: palette.onAccent,
              ),
              onPressed: onAdd,
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceMd),
        if (vaccines.isEmpty)
          PixelCard(
            child: Text(
              'No vaccines logged yet. Adding a Next Booster Due Date automatically creates a Calendar alert!',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          for (final vac in vaccines)
            Padding(
              padding: const EdgeInsets.only(bottom: AppConstants.spaceMd),
              child: PixelCard(
                accentBarColor: palette.vit,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    vac.vaccineName,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.surfaceAlt,
                                      border: Border.all(
                                        color: palette.vit,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Text(
                                      'DOSE ${vac.doseNumber}',
                                      style: RpgTheme.pixelDisplay(
                                        color: palette.vit,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Taken: ${DateFormat('MMM d, yyyy').format(vac.dateTaken)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Delete vaccine record',
                          onPressed: () => onDelete(vac.id),
                          icon: Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: palette.inkMuted,
                          ),
                        ),
                      ],
                    ),
                    if (vac.nextDueDate != null) ...[
                      const SizedBox(height: AppConstants.spaceSm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.spaceSm,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: palette.goldSurface,
                          border: Border.all(color: palette.gold, width: 1.5),
                        ),
                        child: Text(
                          'NEXT BOOSTER: ${DateFormat('MMM d, yyyy').format(vac.nextDueDate!)} • SYNCED TO CALENDAR',
                          style: RpgTheme.pixelDisplay(
                            color: palette.gold,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ],
                    if (vac.clinicNotes.isNotEmpty) ...[
                      const SizedBox(height: AppConstants.spaceSm),
                      Text(
                        vac.clinicNotes,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                    if (vac.driveFileId != null) ...[
                      const SizedBox(height: AppConstants.spaceSm),
                      Row(
                        children: [
                          PixelSprite(
                            PixelSpriteType.cloudDrive,
                            size: 16,
                            primaryColor: palette.intStat,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Drive card linked (${vac.driveFileId})',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: palette.intStat),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _HealthRecordsTab extends StatelessWidget {
  const _HealthRecordsTab({
    required this.records,
    required this.selectedCategory,
    required this.onSelectCategory,
    required this.onAdd,
    required this.onDelete,
  });

  final List<HealthRecord> records;
  final String selectedCategory;
  final ValueChanged<String> onSelectCategory;
  final VoidCallback onAdd;
  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final filtered = selectedCategory == 'All'
        ? records
        : records.where((r) => r.category == selectedCategory).toList();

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
                'HEALTH RECORDS (${filtered.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            PixelButton(
              label: 'ADD RECORD',
              leading: PixelSprite(
                PixelSpriteType.plusPixel,
                size: AppConstants.iconSm,
                primaryColor: palette.onAccent,
              ),
              onPressed: onAdd,
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceSm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final cat in ['All', ...HealthRecord.categories])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap: () => onSelectCategory(cat),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selectedCategory == cat
                            ? palette.goldSurface
                            : palette.surface,
                        border: Border.all(
                          color: selectedCategory == cat
                              ? palette.gold
                              : palette.borderSubtle,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        cat.toUpperCase(),
                        style: RpgTheme.pixelDisplay(
                          color: selectedCategory == cat
                              ? palette.gold
                              : palette.inkMuted,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spaceMd),
        if (filtered.isEmpty)
          PixelCard(
            child: Text(
              'No health records in this category.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          for (final rec in filtered)
            Padding(
              padding: const EdgeInsets.only(bottom: AppConstants.spaceMd),
              child: PixelCard(
                accentBarColor: palette.intStat,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    rec.title,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.surfaceAlt,
                                      border: Border.all(
                                        color: palette.intStat,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Text(
                                      rec.category.toUpperCase(),
                                      style: RpgTheme.pixelDisplay(
                                        color: palette.intStat,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat('MMM d, yyyy').format(rec.recordDate),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Delete record',
                          onPressed: () => onDelete(rec.id),
                          icon: Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: palette.inkMuted,
                          ),
                        ),
                      ],
                    ),
                    if (rec.notes.isNotEmpty) ...[
                      const SizedBox(height: AppConstants.spaceSm),
                      Text(
                        rec.notes,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                    if (rec.driveFileId != null) ...[
                      const SizedBox(height: AppConstants.spaceSm),
                      Row(
                        children: [
                          PixelSprite(
                            PixelSpriteType.cloudDrive,
                            size: 16,
                            primaryColor: palette.intStat,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Drive PDF linked (${rec.driveFileId})',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: palette.intStat),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _BodyStatusTab extends StatelessWidget {
  const _BodyStatusTab({
    required this.profile,
    required this.latestWeight,
    required this.onLogWeight,
    required this.onEditBodyMetrics,
  });

  final AdventurerProfile? profile;
  final WeightSnapshot? latestWeight;
  final VoidCallback onLogWeight;
  final VoidCallback? onEditBodyMetrics;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final bmi = RpgEngine.calculateBmi(
      heightCm: profile?.heightCm,
      weightKg: latestWeight?.weightKg,
      targetWeightKg: profile?.targetWeightKg,
    );

    final bmiColor = switch (bmi?.category) {
      BmiCategory.healthy => palette.vit,
      BmiCategory.underweight => palette.intStat,
      BmiCategory.overweight => palette.gold,
      BmiCategory.obese => palette.str,
      null => palette.inkMuted,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spaceLg,
        AppConstants.spaceSm,
        AppConstants.spaceLg,
        80,
      ),
      children: [
        PixelCard(
          accentBarColor: bmiColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const PixelSprite(PixelSpriteType.heartVit, size: 24),
                  const SizedBox(width: AppConstants.spaceSm),
                  Expanded(
                    child: Text(
                      'BODY STATUS & AUTO-BMI',
                      style: RpgTheme.pixelDisplay(
                        color: bmiColor,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceLg),
              Wrap(
                spacing: AppConstants.spaceMd,
                runSpacing: AppConstants.spaceMd,
                children: [
                  _MetricTile(
                    label: 'HEIGHT',
                    value: profile?.heightCm != null
                        ? '${profile!.heightCm!.toStringAsFixed(0)} cm'
                        : '--',
                  ),
                  _MetricTile(
                    label: 'CURRENT WEIGHT',
                    value: latestWeight != null
                        ? '${latestWeight!.weightKg.toStringAsFixed(1)} kg'
                        : '--',
                  ),
                  _MetricTile(
                    label: 'TARGET WEIGHT',
                    value: profile?.targetWeightKg != null
                        ? '${profile!.targetWeightKg!.toStringAsFixed(1)} kg'
                        : '--',
                  ),
                  _MetricTile(
                    label: 'BMI',
                    value: bmi != null
                        ? '${bmi.bmi.toStringAsFixed(1)} (${bmi.categoryLabel})'
                        : '--',
                    accentColor: bmiColor,
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceLg),
              // 4-Band Visual BMI Spectrum
              Row(
                children: [
                  _BmiBand(
                    label: '<18.5',
                    name: 'Under',
                    color: palette.intStat,
                    active: bmi?.category == BmiCategory.underweight,
                  ),
                  const SizedBox(width: 4),
                  _BmiBand(
                    label: '18.5–24.9',
                    name: 'Healthy',
                    color: palette.vit,
                    active: bmi?.category == BmiCategory.healthy,
                  ),
                  const SizedBox(width: 4),
                  _BmiBand(
                    label: '25–29.9',
                    name: 'Over',
                    color: palette.goldFill,
                    active: bmi?.category == BmiCategory.overweight,
                  ),
                  const SizedBox(width: 4),
                  _BmiBand(
                    label: '30+',
                    name: 'Obese',
                    color: palette.str,
                    active: bmi?.category == BmiCategory.obese,
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceLg),
              Wrap(
                spacing: AppConstants.spaceSm,
                runSpacing: AppConstants.spaceSm,
                children: [
                  PixelButton(
                    label: 'LOG WEIGHT (+${RpgEngine.weightLogVitXp} VIT)',
                    onPressed: onLogWeight,
                  ),
                  if (onEditBodyMetrics != null)
                    PixelButton(
                      label: 'EDIT HEIGHT / TARGET',
                      variant: PixelButtonVariant.secondary,
                      onPressed: onEditBodyMetrics,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeightChartTab extends StatelessWidget {
  const _WeightChartTab({
    required this.weightLogs,
    required this.targetWeightKg,
    required this.onLogWeight,
  });

  final List<WeightSnapshot> weightLogs;
  final double? targetWeightKg;
  final VoidCallback onLogWeight;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    // Plot chronologically left -> right
    final chrono = List<WeightSnapshot>.from(weightLogs)
      ..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));

    final spots = <FlSpot>[
      for (var i = 0; i < chrono.length; i++)
        FlSpot(i.toDouble(), chrono[i].weightKg),
    ];

    double minY = 50;
    double maxY = 80;
    if (chrono.isNotEmpty) {
      final weights = [
        ...chrono.map((w) => w.weightKg),
        ?targetWeightKg,
      ];
      minY = (weights.reduce((a, b) => a < b ? a : b) - 2).floorToDouble();
      maxY = (weights.reduce((a, b) => a > b ? a : b) + 2).ceilToDouble();
    }

    final delta = chrono.length >= 2
        ? chrono.last.weightKg - chrono.first.weightKg
        : 0.0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spaceLg,
        AppConstants.spaceSm,
        AppConstants.spaceLg,
        80,
      ),
      children: [
        PixelCard(
          accentBarColor: palette.vit,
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
                          'WEIGHT TRACKING TREND',
                          style: RpgTheme.pixelDisplay(
                            color: palette.vit,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          chrono.length >= 2
                              ? 'Overall change: ${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} kg across ${chrono.length} logs'
                              : 'Log at least 2 entries to see your trend curve.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  PixelButton(
                    label: 'LOG WEIGHT',
                    onPressed: onLogWeight,
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceLg),
              SizedBox(
                height: 240,
                child: spots.isEmpty
                    ? Center(
                        child: Text(
                          'No weight logs yet.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      )
                    : LineChart(
                        LineChartData(
                          minY: minY,
                          maxY: maxY,
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: palette.borderSubtle,
                              strokeWidth: 1,
                              dashArray: [4, 4],
                            ),
                          ),
                          borderData: FlBorderData(
                            show: true,
                            border: Border.all(
                              color: palette.border,
                              width: 2,
                            ),
                          ),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 42,
                                getTitlesWidget: (v, _) => Text(
                                  v.toStringAsFixed(0),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 28,
                                interval: 1,
                                getTitlesWidget: (v, _) {
                                  final idx = v.round();
                                  if (idx < 0 || idx >= chrono.length) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      DateFormat('M/d').format(
                                        chrono[idx].loggedAt,
                                      ),
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          extraLinesData: targetWeightKg == null
                              ? null
                              : ExtraLinesData(
                                  horizontalLines: [
                                    HorizontalLine(
                                      y: targetWeightKg!,
                                      color: palette.gold,
                                      strokeWidth: 2,
                                      dashArray: [6, 4],
                                      label: HorizontalLineLabel(
                                        show: true,
                                        alignment: Alignment.topRight,
                                        style: RpgTheme.pixelDisplay(
                                          color: palette.gold,
                                          fontSize: 9,
                                        ),
                                        labelResolver: (_) =>
                                            'GOAL ${targetWeightKg!.toStringAsFixed(1)} KG',
                                      ),
                                    ),
                                  ],
                                ),
                          lineBarsData: [
                            LineChartBarData(
                              spots: spots,
                              isCurved: false,
                              color: palette.vit,
                              barWidth: 3,
                              dotData: FlDotData(
                                show: true,
                                getDotPainter: (_, _, _, _) =>
                                    FlDotSquarePainter(
                                      size: 7,
                                      color: palette.goldFill,
                                      strokeWidth: 2,
                                      strokeColor: palette.border,
                                    ),
                              ),
                              belowBarData: BarAreaData(
                                show: true,
                                color: palette.vit.withValues(alpha: 0.14),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spaceLg),
        Text(
          'WEIGHT LOG HISTORY (${weightLogs.length})',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: AppConstants.spaceSm),
        if (weightLogs.isNotEmpty)
          PixelCard(
            padding: const EdgeInsets.all(AppConstants.spaceMd),
            child: Column(
              children: [
                for (var i = 0; i < weightLogs.length; i++) ...[
                  if (i > 0) Divider(color: palette.borderSubtle, height: 14),
                  Row(
                    children: [
                      Text(
                        '${weightLogs[i].weightKg.toStringAsFixed(1)} kg',
                        style: RpgTheme.pixelDisplay(
                          color: palette.ink,
                          fontSize: 12,
                        ),
                      ),
                      if (weightLogs[i].bodyFatPct != null) ...[
                        const SizedBox(width: 10),
                        Text(
                          '${weightLogs[i].bodyFatPct!.toStringAsFixed(1)}% fat',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const Spacer(),
                      Text(
                        DateFormat('MMM d, yyyy').format(weightLogs[i].loggedAt),
                        style: Theme.of(context).textTheme.bodySmall,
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

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    this.accentColor,
  });

  final String label;
  final String value;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    return Container(
      constraints: const BoxConstraints(minWidth: 150),
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        border: Border.all(
          color: accentColor ?? palette.borderSubtle,
          width: AppConstants.pixelBorderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: RpgTheme.pixelDisplay(
              color: palette.inkMuted,
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: RpgTheme.pixelDisplay(
              color: accentColor ?? palette.ink,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _BmiBand extends StatelessWidget {
  const _BmiBand({
    required this.label,
    required this.name,
    required this.color,
    required this.active,
  });

  final String label;
  final String name;
  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: active ? color : palette.surfaceAlt,
          border: Border.all(
            color: active ? palette.border : palette.borderSubtle,
            width: active ? 2 : 1.5,
          ),
        ),
        child: Column(
          children: [
            Text(
              name.toUpperCase(),
              style: RpgTheme.pixelDisplay(
                color: active ? palette.onAccent : palette.ink,
                fontSize: 9,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 10,
                color: active ? palette.onAccent : palette.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showVaccineDialog(
  BuildContext context, {
  required Future<void> Function({
    required String vaccineName,
    required int doseNumber,
    required DateTime dateTaken,
    DateTime? nextDueDate,
    required String clinicNotes,
    String? driveFileId,
  })
  onSave,
  required Future<dynamic> Function(String fileName) onAttachMockFile,
}) async {
  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  final doseCtrl = TextEditingController(text: '1');
  final notesCtrl = TextEditingController();
  var dateTaken = DateTime.now();
  DateTime? nextDueDate;
  String? attachedFileId;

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
                        'ADD VACCINE RECORD',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppConstants.spaceLg),
                      TextFormField(
                        controller: nameCtrl,
                        autofocus: true,
                        decoration: const InputDecoration(
                          labelText: 'Vaccine Name',
                          hintText: 'e.g. Tetanus / Flu / HPV',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter a vaccine name.'
                            : null,
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      TextFormField(
                        controller: doseCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Dose Number',
                        ),
                        validator: (v) => (int.tryParse(v ?? '') ?? 0) < 1
                            ? 'Enter a valid dose number.'
                            : null,
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: dateTaken,
                                  firstDate: DateTime(1990),
                                  lastDate: DateTime.now(),
                                );
                                if (picked != null) {
                                  setState(() => dateTaken = picked);
                                }
                              },
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Date Taken',
                                ),
                                child: Text(
                                  DateFormat('yyyy-MM-dd').format(dateTaken),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppConstants.spaceSm),
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate:
                                      nextDueDate ??
                                      DateTime.now().add(
                                        const Duration(days: 30),
                                      ),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2100),
                                );
                                if (picked != null) {
                                  setState(() => nextDueDate = picked);
                                }
                              },
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Next Booster (Auto-Cal)',
                                ),
                                child: Text(
                                  nextDueDate != null
                                      ? DateFormat('yyyy-MM-dd')
                                          .format(nextDueDate!)
                                      : 'Optional',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      TextFormField(
                        controller: notesCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Clinic / Reaction Notes',
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceSm),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () async {
                            final res = await onAttachMockFile(
                              '${nameCtrl.text.isEmpty ? "vaccine" : nameCtrl.text}_card.pdf',
                            );
                            setState(
                              () => attachedFileId = res.driveFileId as String?,
                            );
                          },
                          icon: const Icon(Icons.attach_file, size: 18),
                          label: Text(
                            attachedFileId == null
                                ? 'Attach Vaccine Card (Drive Interface)'
                                : 'Attached: $attachedFileId',
                          ),
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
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
                            label: 'SAVE VACCINE',
                            onPressed: () async {
                              if (!(formKey.currentState?.validate() ?? false)) {
                                return;
                              }
                              await onSave(
                                vaccineName: nameCtrl.text.trim(),
                                doseNumber: int.parse(doseCtrl.text.trim()),
                                dateTaken: dateTaken,
                                nextDueDate: nextDueDate,
                                clinicNotes: notesCtrl.text.trim(),
                                driveFileId: attachedFileId,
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

Future<void> _showHealthRecordDialog(
  BuildContext context, {
  required Future<void> Function({
    required String title,
    required String category,
    required DateTime recordDate,
    required String notes,
    String? driveFileId,
  })
  onSave,
  required Future<dynamic> Function(String fileName) onAttachMockFile,
}) async {
  final formKey = GlobalKey<FormState>();
  final titleCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  var category = HealthRecord.categories.first;
  var recordDate = DateTime.now();
  String? attachedFileId;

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
                        'ADD HEALTH RECORD',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppConstants.spaceLg),
                      TextFormField(
                        controller: titleCtrl,
                        autofocus: true,
                        decoration: const InputDecoration(
                          labelText: 'Title',
                          hintText: 'e.g. Blood Lab Panel',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter a record title.'
                            : null,
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: category,
                              decoration: const InputDecoration(
                                labelText: 'Category',
                              ),
                              items: [
                                for (final c in HealthRecord.categories)
                                  DropdownMenuItem(value: c, child: Text(c)),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => category = v);
                              },
                            ),
                          ),
                          const SizedBox(width: AppConstants.spaceSm),
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: recordDate,
                                  firstDate: DateTime(1990),
                                  lastDate: DateTime.now(),
                                );
                                if (picked != null) {
                                  setState(() => recordDate = picked);
                                }
                              },
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Record Date',
                                ),
                                child: Text(
                                  DateFormat('yyyy-MM-dd').format(recordDate),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      TextFormField(
                        controller: notesCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Doctor / Lab Notes',
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceSm),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () async {
                            final res = await onAttachMockFile(
                              '${titleCtrl.text.isEmpty ? "health" : titleCtrl.text}.pdf',
                            );
                            setState(
                              () => attachedFileId = res.driveFileId as String?,
                            );
                          },
                          icon: const Icon(Icons.attach_file, size: 18),
                          label: Text(
                            attachedFileId == null
                                ? 'Attach PDF / Report (Drive Interface)'
                                : 'Attached: $attachedFileId',
                          ),
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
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
                            label: 'SAVE RECORD',
                            onPressed: () async {
                              if (!(formKey.currentState?.validate() ?? false)) {
                                return;
                              }
                              await onSave(
                                title: titleCtrl.text.trim(),
                                category: category,
                                recordDate: recordDate,
                                notes: notesCtrl.text.trim(),
                                driveFileId: attachedFileId,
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
