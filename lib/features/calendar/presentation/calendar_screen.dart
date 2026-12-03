// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy_material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/rpg_palette.dart';
import '../../../core/theme/rpg_theme.dart';
import '../../../core/widgets/pixel_button.dart';
import '../../../core/widgets/pixel_card.dart';
import '../../../core/widgets/pixel_sprites.dart';
import '../domain/calendar_models.dart';
import 'calendar_providers.dart';

/// Milestone 5 — Unified Custom Calendar:
/// Aggregates Appointments, Yearly Recurring Birthdays (auto-age), Vaccine
/// Boosters (auto-linked from Health), Completed Task Records, and Diary
/// Activities, with filter chips and local notification scheduling.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  CalendarFormat _format = CalendarFormat.month;
  final Set<TimelineSource> _enabledFilters = TimelineSource.values.toSet();

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final aggregated = ref.watch(calendarAggregatedDataProvider);
    final actions = ref.read(calendarActionsProvider);

    List<UnifiedTimelineItem> itemsForDay(DateTime day) {
      return buildUnifiedTimelineForDay(
        day: day,
        events: aggregated.events,
        taskLogs: aggregated.taskLogs,
        diaryEntries: aggregated.diaryEntries,
        enabledFilters: _enabledFilters,
      );
    }

    final selectedItems = itemsForDay(_selectedDay);

    final filterBar = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final entry in const [
            (TimelineSource.appointment, 'APPOINTMENTS'),
            (TimelineSource.birthday, 'BIRTHDAYS'),
            (TimelineSource.vaccine, 'VACCINES'),
            (TimelineSource.taskLog, 'TASKS'),
            (TimelineSource.diaryActivity, 'ACTIVITIES'),
            (TimelineSource.custom, 'CUSTOM'),
          ])
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: InkWell(
                onTap: () => setState(() {
                  if (_enabledFilters.contains(entry.$1)) {
                    if (_enabledFilters.length > 1) {
                      _enabledFilters.remove(entry.$1);
                    }
                  } else {
                    _enabledFilters.add(entry.$1);
                  }
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _enabledFilters.contains(entry.$1)
                        ? palette.goldSurface
                        : palette.surface,
                    border: Border.all(
                      color: _enabledFilters.contains(entry.$1)
                          ? _colorForSource(entry.$1, palette)
                          : palette.borderSubtle,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        color: _colorForSource(entry.$1, palette),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        entry.$2,
                        style: RpgTheme.pixelDisplay(
                          color: _enabledFilters.contains(entry.$1)
                              ? palette.ink
                              : palette.inkMuted,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final calendarCard = PixelCard(
      accentBarColor: palette.intStat,
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      child: legacy_material.Material(
        type: legacy_material.MaterialType.transparency,
        child: TableCalendar<UnifiedTimelineItem>(
        firstDay: DateTime(2015, 1, 1),
        lastDay: DateTime(2060, 12, 31),
        focusedDay: _focusedDay,
        calendarFormat: _format,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        eventLoader: itemsForDay,
        onDaySelected: (selected, focused) {
          setState(() {
            _selectedDay = DateTime(selected.year, selected.month, selected.day);
            _focusedDay = focused;
          });
        },
        onFormatChanged: (fmt) => setState(() => _format = fmt),
        onPageChanged: (focused) => _focusedDay = focused,
        headerStyle: HeaderStyle(
          titleCentered: true,
          formatButtonVisible: true,
          formatButtonShowsNext: false,
          titleTextStyle: RpgTheme.pixelDisplay(
            color: palette.ink,
            fontSize: 13,
          ),
          formatButtonTextStyle: RpgTheme.pixelDisplay(
            color: palette.ink,
            fontSize: 10,
          ),
          formatButtonDecoration: BoxDecoration(
            color: palette.surfaceAlt,
            border: Border.all(color: palette.border, width: 1.5),
          ),
          leftChevronIcon: Icon(Icons.chevron_left, color: palette.ink),
          rightChevronIcon: Icon(Icons.chevron_right, color: palette.ink),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: RpgTheme.pixelDisplay(
            color: palette.inkMuted,
            fontSize: 10,
          ),
          weekendStyle: RpgTheme.pixelDisplay(
            color: palette.str,
            fontSize: 10,
          ),
        ),
        calendarStyle: CalendarStyle(
          outsideDaysVisible: false,
          defaultTextStyle: Theme.of(context).textTheme.bodyMedium!,
          weekendTextStyle: Theme.of(context).textTheme.bodyMedium!.copyWith(
            color: palette.str,
          ),
          todayDecoration: BoxDecoration(
            color: palette.goldSurface,
            border: Border.all(color: palette.gold, width: 2),
          ),
          todayTextStyle: RpgTheme.pixelDisplay(
            color: palette.gold,
            fontSize: 11,
          ),
          selectedDecoration: BoxDecoration(
            color: palette.intStat,
            border: Border.all(color: palette.border, width: 2),
          ),
          selectedTextStyle: RpgTheme.pixelDisplay(
            color: palette.onAccent,
            fontSize: 11,
          ),
          markersMaxCount: 4,
        ),
        calendarBuilders: CalendarBuilders<UnifiedTimelineItem>(
          markerBuilder: (context, day, events) {
            if (events.isEmpty) return null;
            final distinctSources = events.map((e) => e.source).toSet().take(4);
            return Positioned(
              bottom: 3,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final src in distinctSources)
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      color: _colorForSource(src, palette),
                    ),
                ],
              ),
            );
          },
        ),
      ),
      ),
    );

    final timelineCard = PixelCard(
      accentBarColor: palette.goldFill,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const PixelSprite(PixelSpriteType.calendarChronicle, size: 22),
              const SizedBox(width: AppConstants.spaceSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEE, MMM d, yyyy')
                          .format(_selectedDay)
                          .toUpperCase(),
                      style: RpgTheme.pixelDisplay(
                        color: palette.ink,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '${selectedItems.length} timeline items',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              PixelButton(
                label: 'ADD EVENT',
                leading: PixelSprite(
                  PixelSpriteType.plusPixel,
                  size: AppConstants.iconSm,
                  primaryColor: palette.onAccent,
                ),
                onPressed: () => _showAddEventDialog(
                  context,
                  initialDate: _selectedDay,
                  onSave:
                      ({
                        required title,
                        required startAt,
                        required eventType,
                        required isRecurringYearly,
                        birthYear,
                        notifyBeforeMins,
                      }) async {
                        await actions.saveEvent(
                          title: title,
                          startAt: startAt,
                          eventType: eventType,
                          isRecurringYearly: isRecurringYearly,
                          birthYear: birthYear,
                          notifyBeforeMins: notifyBeforeMins,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                notifyBeforeMins != null
                                    ? 'Event saved & reminder scheduled!'
                                    : 'Event added to Chronicle.',
                              ),
                            ),
                          );
                        }
                      },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceMd),
          if (selectedItems.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceLg),
              decoration: BoxDecoration(
                color: palette.surfaceAlt,
                border: Border.all(color: palette.borderSubtle, width: 1.5),
              ),
              child: Text(
                'A peaceful day in the chronicle. Tap "ADD EVENT" to schedule an appointment or yearly birthday.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            for (final item in selectedItems)
              Padding(
                padding: const EdgeInsets.only(bottom: AppConstants.spaceSm),
                child: Container(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  decoration: BoxDecoration(
                    color: palette.surfaceAlt,
                    border: Border(
                      left: BorderSide(
                        color: _colorForSource(item.source, palette),
                        width: 4,
                      ),
                      top: BorderSide(color: palette.borderSubtle, width: 1.5),
                      right: BorderSide(
                        color: palette.borderSubtle,
                        width: 1.5,
                      ),
                      bottom: BorderSide(
                        color: palette.borderSubtle,
                        width: 1.5,
                      ),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PixelSprite(
                        _spriteForSource(item.source),
                        size: AppConstants.iconMd,
                      ),
                      const SizedBox(width: AppConstants.spaceMd),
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
                                  item.title,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontSize: 14),
                                ),
                                if (item.badgeText != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.surface,
                                      border: Border.all(
                                        color: _colorForSource(
                                          item.source,
                                          palette,
                                        ),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Text(
                                      item.badgeText!,
                                      style: RpgTheme.pixelDisplay(
                                        color: _colorForSource(
                                          item.source,
                                          palette,
                                        ),
                                        fontSize: 9,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.subtitle,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (item.deletableEventId != null)
                        IconButton(
                          tooltip: 'Delete event',
                          onPressed: () =>
                              actions.deleteEvent(item.deletableEventId!),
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
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spaceLg,
            AppConstants.spaceMd,
            AppConstants.spaceLg,
            AppConstants.spaceSm,
          ),
          child: filterBar,
        ),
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
                      Expanded(flex: 5, child: calendarCard),
                      const SizedBox(width: AppConstants.spaceLg),
                      Expanded(flex: 5, child: timelineCard),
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
                  calendarCard,
                  const SizedBox(height: AppConstants.spaceMd),
                  timelineCard,
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Color _colorForSource(TimelineSource source, RpgPalette palette) {
    return switch (source) {
      TimelineSource.appointment => palette.intStat,
      TimelineSource.birthday => palette.str,
      TimelineSource.vaccine => palette.vit,
      TimelineSource.taskLog => palette.gold,
      TimelineSource.diaryActivity => palette.wis,
      TimelineSource.custom => palette.inkMuted,
    };
  }

  PixelSpriteType _spriteForSource(TimelineSource source) {
    return switch (source) {
      TimelineSource.appointment => PixelSpriteType.calendarChronicle,
      TimelineSource.birthday => PixelSpriteType.cakeBirthday,
      TimelineSource.vaccine => PixelSpriteType.potionHealth,
      TimelineSource.taskLog => PixelSpriteType.swordTasks,
      TimelineSource.diaryActivity => PixelSpriteType.bookDiary,
      TimelineSource.custom => PixelSpriteType.starCustom,
    };
  }
}

Future<void> _showAddEventDialog(
  BuildContext context, {
  required DateTime initialDate,
  required Future<void> Function({
    required String title,
    required DateTime startAt,
    required CalendarEventType eventType,
    required bool isRecurringYearly,
    int? birthYear,
    int? notifyBeforeMins,
  })
  onSave,
}) async {
  final formKey = GlobalKey<FormState>();
  final titleCtrl = TextEditingController();
  final birthYearCtrl = TextEditingController();
  var eventType = CalendarEventType.appointment;
  var date = initialDate;
  var time = const TimeOfDay(hour: 10, minute: 0);
  var recurringYearly = false;
  int? notifyMins = 60;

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
                        'ADD CHRONICLE EVENT',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppConstants.spaceLg),
                      TextFormField(
                        controller: titleCtrl,
                        autofocus: true,
                        decoration: const InputDecoration(
                          labelText: 'Event Title',
                          hintText: "e.g. Alex's Birthday / Dentist Visit",
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter an event title.'
                            : null,
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      DropdownButtonFormField<CalendarEventType>(
                        initialValue: eventType,
                        decoration: const InputDecoration(
                          labelText: 'Event Type',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: CalendarEventType.appointment,
                            child: Text('Appointment'),
                          ),
                          DropdownMenuItem(
                            value: CalendarEventType.birthday,
                            child: Text('Birthday (Yearly Recurring)'),
                          ),
                          DropdownMenuItem(
                            value: CalendarEventType.custom,
                            child: Text('Custom'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              eventType = v;
                              if (v == CalendarEventType.birthday) {
                                recurringYearly = true;
                              }
                            });
                          }
                        },
                      ),
                      const SizedBox(height: AppConstants.spaceMd),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: date,
                                  firstDate: DateTime(1920),
                                  lastDate: DateTime(2100),
                                );
                                if (picked != null) {
                                  setState(() => date = picked);
                                }
                              },
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Date',
                                ),
                                child: Text(
                                  DateFormat('yyyy-MM-dd').format(date),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppConstants.spaceSm),
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final picked = await showTimePicker(
                                  context: context,
                                  initialTime: time,
                                );
                                if (picked != null) {
                                  setState(() => time = picked);
                                }
                              },
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Time',
                                ),
                                child: Text(time.format(context)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (eventType == CalendarEventType.birthday) ...[
                        const SizedBox(height: AppConstants.spaceMd),
                        TextFormField(
                          controller: birthYearCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Birth Year (optional, for auto-age)',
                            hintText: 'e.g. 1995',
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return null;
                            final yr = int.tryParse(v.trim());
                            if (yr == null || yr < 1900 || yr > 2100) {
                              return 'Enter a 4-digit birth year.';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: AppConstants.spaceMd),
                      DropdownButtonFormField<int?>(
                        initialValue: notifyMins,
                        decoration: const InputDecoration(
                          labelText: 'Local Notification Reminder',
                        ),
                        items: const [
                          DropdownMenuItem<int?>(
                            value: null,
                            child: Text('No reminder'),
                          ),
                          DropdownMenuItem<int?>(
                            value: 15,
                            child: Text('15 minutes before'),
                          ),
                          DropdownMenuItem<int?>(
                            value: 60,
                            child: Text('1 hour before'),
                          ),
                          DropdownMenuItem<int?>(
                            value: 1440,
                            child: Text('1 day before'),
                          ),
                        ],
                        onChanged: (v) => setState(() => notifyMins = v),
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
                            label: 'SAVE EVENT',
                            onPressed: () async {
                              if (!(formKey.currentState?.validate() ?? false)) {
                                return;
                              }
                              final startAt = DateTime(
                                date.year,
                                date.month,
                                date.day,
                                time.hour,
                                time.minute,
                              );
                              await onSave(
                                title: titleCtrl.text.trim(),
                                startAt: startAt,
                                eventType: eventType,
                                isRecurringYearly:
                                    recurringYearly ||
                                    eventType == CalendarEventType.birthday,
                                birthYear: int.tryParse(
                                  birthYearCtrl.text.trim(),
                                ),
                                notifyBeforeMins: notifyMins,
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
