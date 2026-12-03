import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/demo_data_store.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../../core/services/notification_service.dart';
import '../../diary/domain/diary_models.dart';
import '../../diary/presentation/diary_providers.dart';
import '../../tasks/domain/task_models.dart';
import '../../tasks/presentation/tasks_providers.dart';
import '../data/calendar_repository.dart';
import '../domain/calendar_models.dart';

final calendarRepositoryProvider = Provider<CalendarRepository>((ref) {
  final bootstrap = ref.watch(firebaseBootstrapProvider);
  final user = ref.watch(currentUserProvider);
  final notifications = ref.watch(notificationServiceProvider);
  if (!bootstrap.isConfigured || user == null || user.isDemo) {
    return DemoCalendarRepository(
      ref.watch(demoDataStoreProvider),
      notifications,
    );
  }
  return FirestoreCalendarRepository(notifications: notifications);
});

final calendarEventsStreamProvider = StreamProvider<List<CalendarEvent>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;
  return ref.watch(calendarRepositoryProvider).watchEvents(uid);
});

/// Aggregates Calendar Events, yearly Birthdays (auto-age), Vaccine Boosters,
/// Completed Task Records, and Diary Activities for any given [day].
List<UnifiedTimelineItem> buildUnifiedTimelineForDay({
  required DateTime day,
  required List<CalendarEvent> events,
  required List<TaskCompletionLog> taskLogs,
  required List<DiaryEntry> diaryEntries,
  Set<TimelineSource>? enabledFilters,
}) {
  final dateKey = DateFormat('yyyy-MM-dd').format(day);
  final items = <UnifiedTimelineItem>[];

  // 1. Calendar Events (Appointments, Birthdays, Vaccine Boosters, Custom)
  for (final ev in events) {
    if (!ev.occursOnDate(day)) continue;
    final source = switch (ev.eventType) {
      CalendarEventType.appointment => TimelineSource.appointment,
      CalendarEventType.birthday => TimelineSource.birthday,
      CalendarEventType.vaccine => TimelineSource.vaccine,
      CalendarEventType.custom => TimelineSource.custom,
    };
    if (enabledFilters != null && !enabledFilters.contains(source)) continue;

    String subtitle;
    String? badge;
    if (ev.eventType == CalendarEventType.birthday) {
      final turning = ev.turningAgeInYear(day.year);
      subtitle = turning != null
          ? 'Yearly Birthday • Turning $turning!'
          : 'Yearly Birthday Reminder';
      badge = turning != null ? 'AGE $turning' : 'BIRTHDAY';
    } else if (ev.eventType == CalendarEventType.vaccine) {
      subtitle = 'Auto-synced from Health Vaccine Record';
      badge = 'BOOSTER';
    } else {
      final timeStr = DateFormat('HH:mm').format(ev.startAt);
      subtitle = ev.notifyBeforeMins != null
          ? '$timeStr • Reminder ${ev.notifyBeforeMins}m before'
          : timeStr;
      badge = ev.eventType.name.toUpperCase();
    }

    items.add(
      UnifiedTimelineItem(
        id: 'ev_${ev.id}',
        title: ev.title,
        subtitle: subtitle,
        source: source,
        timestamp: DateTime(
          day.year,
          day.month,
          day.day,
          ev.startAt.hour,
          ev.startAt.minute,
        ),
        badgeText: badge,
        deletableEventId: ev.sourceId == null ? ev.id : null,
      ),
    );
  }

  // 2. Completed Tasks (from task_logs)
  if (enabledFilters == null ||
      enabledFilters.contains(TimelineSource.taskLog)) {
    for (final log in taskLogs) {
      if (log.completedDate != dateKey) continue;
      items.add(
        UnifiedTimelineItem(
          id: 'task_${log.id}',
          title: log.taskTitle,
          subtitle:
              'Completed Task • +${log.xpAwarded} ${log.statKey} XP • +${log.goldAwarded}G',
          source: TimelineSource.taskLog,
          timestamp: log.completedAt,
          badgeText: log.statKey,
        ),
      );
    }
  }

  // 3. Diary Activities (from diary_entries where entry_type == activity)
  if (enabledFilters == null ||
      enabledFilters.contains(TimelineSource.diaryActivity)) {
    for (final entry in diaryEntries) {
      if (entry.date != dateKey ||
          entry.entryType != DiaryEntryType.activity) {
        continue;
      }
      items.add(
        UnifiedTimelineItem(
          id: 'act_${entry.id}',
          title: entry.content,
          subtitle:
              'Diary Activity • ${DateFormat('HH:mm').format(entry.createdAt)} (${entry.deviceTag})',
          source: TimelineSource.diaryActivity,
          timestamp: entry.createdAt,
          badgeText: 'ACTIVITY',
        ),
      );
    }
  }

  items.sort((a, b) => a.timestamp.compareTo(b.timestamp));
  return items;
}

class CalendarActions {
  CalendarActions(this._ref);

  final Ref _ref;

  String get _uid =>
      _ref.read(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;

  CalendarRepository get _repo => _ref.read(calendarRepositoryProvider);

  Future<void> saveEvent({
    String? id,
    required String title,
    required DateTime startAt,
    DateTime? endAt,
    required CalendarEventType eventType,
    bool isRecurringYearly = false,
    int? birthYear,
    int? notifyBeforeMins,
    String colorHex = '#285896',
  }) => _repo.saveEvent(
    _uid,
    id: id,
    title: title,
    startAt: startAt,
    endAt: endAt,
    eventType: eventType,
    isRecurringYearly: isRecurringYearly,
    birthYear: birthYear,
    notifyBeforeMins: notifyBeforeMins,
    colorHex: colorHex,
  );

  Future<void> deleteEvent(String id) => _repo.deleteEvent(_uid, id);
}

final calendarActionsProvider = Provider<CalendarActions>(
  (ref) => CalendarActions(ref),
);

/// Convenient combined provider feeding the Calendar screen.
final calendarAggregatedDataProvider =
    Provider<
      ({
        List<CalendarEvent> events,
        List<TaskCompletionLog> taskLogs,
        List<DiaryEntry> diaryEntries,
      })
    >((ref) {
      return (
        events: ref.watch(calendarEventsStreamProvider).value ?? const [],
        taskLogs: ref.watch(taskLogsStreamProvider).value ?? const [],
        diaryEntries: ref.watch(allDiaryEntriesStreamProvider).value ?? const [],
      );
    });
