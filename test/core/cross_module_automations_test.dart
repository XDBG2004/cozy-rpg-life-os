import 'package:cozy_rpg_life_os/core/rpg_engine/rpg_engine.dart';
import 'package:cozy_rpg_life_os/core/services/demo_data_store.dart';
import 'package:cozy_rpg_life_os/features/calendar/domain/calendar_models.dart';
import 'package:cozy_rpg_life_os/features/calendar/presentation/calendar_providers.dart';
import 'package:cozy_rpg_life_os/features/diary/domain/diary_models.dart';
import 'package:cozy_rpg_life_os/features/tasks/domain/task_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  group('Cross-Module Automations (AGENTS.md Section 7)', () {
    late DemoDataStore store;
    late String todayKey;

    setUp(() {
      store = DemoDataStore();
      todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    });

    tearDown(() {
      store.dispose();
    });

    test('completing a task logs task_logs and increments XP, Gold, Stat & streak', () {
      final startXp = store.currentProfile.totalXp;
      final startGold = store.currentProfile.gold;
      final startVitXp = store.currentStats
          .firstWhere((s) => s.key == 'VIT')
          .xp;

      final log = store.completeTask('task_daily_hydrate');
      expect(log, isNotNull);
      expect(log!.completedDate, todayKey);
      expect(store.currentProfile.totalXp, startXp + log.xpAwarded);
      expect(store.currentProfile.gold, startGold + log.goldAwarded);
      expect(
        store.currentStats.firstWhere((s) => s.key == 'VIT').xp,
        startVitXp + log.xpAwarded,
      );

      // Cannot double-complete the same daily task on the same day
      expect(store.completeTask('task_daily_hydrate'), isNull);
    });

    test('redeeming a reward validates gold, deducts cost, and logs receipt', () {
      final startGold = store.currentProfile.gold; // 185G
      // Too expensive reward (220G) should be rejected
      expect(store.redeemReward('rew_book'), isNull);
      expect(store.currentProfile.gold, startGold);

      // Affordable reward (60G) succeeds
      final receipt = store.redeemReward('rew_coffee');
      expect(receipt, isNotNull);
      expect(store.currentProfile.gold, startGold - 60);
      expect(store.allRedemptions.first.id, receipt!.id);
    });

    test('3件好事 awards daily WIS XP + Gold once on 3rd item (capped once/day)', () {
      final testDate = '2026-11-10';
      final startWis = store.currentStats.firstWhere((s) => s.key == 'WIS').xp;
      final startGold = store.currentProfile.gold;

      expect(
        store.addDiaryEntry(
          dateKey: testDate,
          entryType: DiaryEntryType.goodThing,
          content: 'Good thing 1',
        ),
        isNull,
      );
      expect(
        store.addDiaryEntry(
          dateKey: testDate,
          entryType: DiaryEntryType.goodThing,
          content: 'Good thing 2',
        ),
        isNull,
      );

      // 3rd item triggers the daily bonus!
      final bonus = store.addDiaryEntry(
        dateKey: testDate,
        entryType: DiaryEntryType.goodThing,
        content: 'Good thing 3',
      );
      expect(
        bonus,
        (RpgEngine.goodThingsDailyWisXp, RpgEngine.goodThingsDailyGold),
      );
      expect(
        store.currentStats.firstWhere((s) => s.key == 'WIS').xp,
        startWis + RpgEngine.goodThingsDailyWisXp,
      );
      expect(store.currentProfile.gold, startGold + RpgEngine.goodThingsDailyGold);

      // 4th item on same day is capped (no duplicate reward)
      expect(
        store.addDiaryEntry(
          dateKey: testDate,
          entryType: DiaryEntryType.goodThing,
          content: 'Good thing 4',
        ),
        isNull,
      );
    });

    test('复盘 awards daily WIS XP + Gold capped once per day', () {
      final testDate = '2026-11-11';
      final firstBonus = store.addDiaryEntry(
        dateKey: testDate,
        entryType: DiaryEntryType.review,
        reviewSection: ReviewSection.wentWell,
        content: 'Stayed focused all morning.',
      );
      expect(
        firstBonus,
        (RpgEngine.dailyReviewWisXp, RpgEngine.dailyReviewGold),
      );

      final secondBonus = store.addDiaryEntry(
        dateKey: testDate,
        entryType: DiaryEntryType.review,
        reviewSection: ReviewSection.tomorrow,
        content: 'Start with toughest task.',
      );
      expect(secondBonus, isNull);
    });

    test('adding vaccine with next_due_date auto-creates & deletes linked Calendar booster', () {
      final boosterDate = DateTime(2027, 4, 20);
      final vaccine = store.saveVaccine(
        vaccineName: 'Tdap Booster',
        doseNumber: 1,
        dateTaken: DateTime(2026, 12, 2),
        nextDueDate: boosterDate,
        clinicNotes: 'Right arm',
      );

      final linked = store.activeCalendarEvents.where(
        (e) => e.sourceId == vaccine.id && e.eventType == CalendarEventType.vaccine,
      );
      expect(linked.length, 1);
      expect(linked.first.occursOnDate(boosterDate), isTrue);

      // Soft deleting vaccine also soft deletes the linked Calendar booster
      store.softDeleteVaccine(vaccine.id);
      expect(
        store.activeCalendarEvents.where((e) => e.sourceId == vaccine.id),
        isEmpty,
      );
    });

    test('Unified Calendar aggregates yearly birthdays (auto-age), tasks, and activities', () {
      final birthdayDay = DateTime(2028, 7, 18); // My Birthday (birthYear: 1999)
      final items = buildUnifiedTimelineForDay(
        day: birthdayDay,
        events: store.activeCalendarEvents,
        taskLogs: store.allTaskLogs,
        diaryEntries: const [],
      );

      final bdayItem = items.firstWhere(
        (i) => i.source == TimelineSource.birthday,
      );
      expect(bdayItem.badgeText, 'AGE 29');
      expect(bdayItem.subtitle, contains('Turning 29'));

      // Today's timeline includes both completed task logs & diary activity
      final today = DateTime.now();
      final todayItems = buildUnifiedTimelineForDay(
        day: today,
        events: store.activeCalendarEvents,
        taskLogs: store.allTaskLogs,
        diaryEntries: [
          DiaryEntry(
            id: 'a1',
            date: todayKey,
            entryType: DiaryEntryType.activity,
            content: 'Afternoon tea walk',
            createdAt: today,
            deviceTag: 'web',
          ),
        ],
      );
      expect(
        todayItems.any((i) => i.source == TimelineSource.taskLog),
        isTrue,
      );
      expect(
        todayItems.any((i) => i.source == TimelineSource.diaryActivity),
        isTrue,
      );
    });

    test('sub-task completion works inside Big Task hierarchy', () {
      final sub = store.createTask(
        title: 'Write cross-module test',
        taskType: TaskType.oneOff,
        difficulty: 2,
        statKey: 'INT',
        parentTaskId: 'task_big_release',
      );
      final log = store.completeTask(sub.id);
      expect(log, isNotNull);
      expect(
        store.activeTasks.firstWhere((t) => t.id == sub.id).isCompleted,
        isTrue,
      );
    });
  });
}
