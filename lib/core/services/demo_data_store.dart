import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../features/calendar/domain/calendar_models.dart';
import '../../features/diary/domain/diary_models.dart';
import '../../features/health/domain/health_models.dart';
import '../../features/status/domain/status_models.dart';
import '../../features/tasks/domain/task_models.dart';
import '../rpg_engine/rpg_engine.dart';

/// Shared reactive in-memory store for Local Demo Mode across ALL 5 modules
/// (Status, Tasks & Shop, Diary, Health, and Calendar) so every cross-module
/// automation works live without requiring Firebase credentials.
class DemoDataStore {
  DemoDataStore({Uuid? uuid}) : _uuid = uuid ?? const Uuid() {
    final now = DateTime.now();
    final todayKey = DateFormat('yyyy-MM-dd').format(now);
    final yesterdayKey = DateFormat(
      'yyyy-MM-dd',
    ).format(now.subtract(const Duration(days: 1)));

    // --- Status: Profile & Stats ---
    _profile = AdventurerProfile(
      displayName: 'Tavern Adventurer',
      birthdate: DateTime(1999, 7, 18),
      avatarId: 'knight',
      totalXp: 325,
      gold: 185,
      currentStreak: 5,
      heightCm: 172.0,
      targetWeightKg: 65.0,
    );

    _stats = {
      'VIT': RpgStat.defaults[0].copyWith(xp: 185),
      'WIS': RpgStat.defaults[1].copyWith(xp: 145),
      'INT': RpgStat.defaults[2].copyWith(xp: 230),
      'STR': RpgStat.defaults[3].copyWith(xp: 110),
    };

    // --- Goals ---
    const goalCodingId = 'goal_flutter_mastery';
    const goalHealthId = 'goal_5k_vitality';
    _goals.addAll([
      LifeGoal(
        id: goalCodingId,
        title: 'Ship Cozy Pixel Life OS',
        description: 'Build a personal offline-first RPG life companion across PC & mobile.',
        targetDate: now.add(const Duration(days: 45)),
        status: GoalStatus.active,
        colorHex: '#285896',
        createdAt: now.subtract(const Duration(days: 12)),
      ),
      LifeGoal(
        id: goalHealthId,
        title: 'Run a 5K & Hit Target Weight',
        description: 'Stay active 4x/week, track sleep & reach 65.0 kg comfortably.',
        targetDate: now.add(const Duration(days: 70)),
        status: GoalStatus.active,
        colorHex: '#266F45',
        createdAt: now.subtract(const Duration(days: 20)),
      ),
    ]);

    // --- Tasks (Daily, One-Off, Big + Sub-tasks) ---
    const bigTaskId = 'task_big_release';
    _tasks.addAll([
      RpgTask(
        id: 'task_daily_hydrate',
        title: 'Drink 2L Water & Morning Stretch',
        taskType: TaskType.daily,
        goalId: goalHealthId,
        difficulty: 1,
        statKey: 'VIT',
        xpReward: 15,
        goldReward: 10,
        recurrenceRule: 'daily',
        isCompleted: false,
        streakCount: 6,
        lastCompletedDate: yesterdayKey,
        updatedAt: now,
      ),
      RpgTask(
        id: 'task_daily_code',
        title: 'Deep Focus Coding Session (45m)',
        taskType: TaskType.daily,
        goalId: goalCodingId,
        difficulty: 3,
        statKey: 'INT',
        xpReward: 50,
        goldReward: 35,
        recurrenceRule: 'daily',
        isCompleted: false,
        streakCount: 4,
        lastCompletedDate: todayKey,
        updatedAt: now,
      ),
      RpgTask(
        id: 'task_daily_workout',
        title: 'Evening Strength / Jogging (30m)',
        taskType: TaskType.daily,
        goalId: goalHealthId,
        difficulty: 3,
        statKey: 'STR',
        xpReward: 50,
        goldReward: 35,
        recurrenceRule: 'daily',
        isCompleted: false,
        streakCount: 3,
        lastCompletedDate: yesterdayKey,
        updatedAt: now,
      ),
      RpgTask(
        id: 'task_oneoff_dentist',
        title: 'Book Annual Dental Checkup',
        taskType: TaskType.oneOff,
        goalId: goalHealthId,
        difficulty: 1,
        statKey: 'VIT',
        xpReward: 15,
        goldReward: 10,
        dueDate: now.add(const Duration(days: 3)),
        isCompleted: false,
        updatedAt: now,
      ),
      RpgTask(
        id: bigTaskId,
        title: 'Launch Personal RPG Companion v1.0',
        taskType: TaskType.big,
        goalId: goalCodingId,
        difficulty: 5,
        statKey: 'INT',
        xpReward: 120,
        goldReward: 85,
        dueDate: now.add(const Duration(days: 14)),
        isCompleted: false,
        updatedAt: now,
      ),
      RpgTask(
        id: 'sub_1',
        title: 'Design Parchment Day & Tavern Night themes',
        taskType: TaskType.oneOff,
        goalId: goalCodingId,
        parentTaskId: bigTaskId,
        difficulty: 2,
        statKey: 'INT',
        xpReward: 30,
        goldReward: 20,
        isCompleted: true,
        updatedAt: now.subtract(const Duration(hours: 3)),
      ),
      RpgTask(
        id: 'sub_2',
        title: 'Wire offline-first Firestore sync & tests',
        taskType: TaskType.oneOff,
        goalId: goalCodingId,
        parentTaskId: bigTaskId,
        difficulty: 2,
        statKey: 'INT',
        xpReward: 30,
        goldReward: 20,
        isCompleted: false,
        updatedAt: now,
      ),
      RpgTask(
        id: 'sub_3',
        title: 'Package Android APK & Web PWA build',
        taskType: TaskType.oneOff,
        goalId: goalCodingId,
        parentTaskId: bigTaskId,
        difficulty: 3,
        statKey: 'INT',
        xpReward: 50,
        goldReward: 35,
        isCompleted: false,
        updatedAt: now,
      ),
    ]);

    // --- Initial Task Completion Logs (auto-pulled into Diary & Calendar!) ---
    _taskLogs.addAll([
      TaskCompletionLog(
        id: _uuid.v4(),
        taskId: 'task_daily_code',
        taskTitle: 'Deep Focus Coding Session (45m)',
        statKey: 'INT',
        completedDate: todayKey,
        completedAt: now.subtract(const Duration(hours: 2)),
        xpAwarded: 50,
        goldAwarded: 35,
      ),
      TaskCompletionLog(
        id: _uuid.v4(),
        taskId: 'sub_1',
        taskTitle: 'Design Parchment Day & Tavern Night themes',
        statKey: 'INT',
        completedDate: todayKey,
        completedAt: now.subtract(const Duration(hours: 3)),
        xpAwarded: 30,
        goldAwarded: 20,
      ),
    ]);

    // --- Bonus Reward Shop & Redemptions ---
    _rewards.addAll([
      const ShopReward(
        id: 'rew_coffee',
        title: 'Artisan Matcha or Specialty Coffee',
        costGold: 60,
        iconId: 'potion',
        description: 'Treat yourself to a slow afternoon cafe drink.',
      ),
      const ShopReward(
        id: 'rew_game_hr',
        title: '1 Hour Guilt-Free Cozy Gaming',
        costGold: 80,
        iconId: 'sword',
        description: 'Unwind with Stardew Valley or your favorite indie RPG.',
      ),
      const ShopReward(
        id: 'rew_book',
        title: 'Buy a New Book or Game DLC',
        costGold: 220,
        iconId: 'book',
        description: 'Unlock a wishlist title after stacking quest gold.',
      ),
      const ShopReward(
        id: 'rew_movie',
        title: 'Weekend Movie & Snack Night',
        costGold: 120,
        iconId: 'star',
        description: 'Pick a film and enjoy a cozy tavern snack platter.',
      ),
    ]);

    _redemptions.add(
      RewardRedemption(
        id: _uuid.v4(),
        rewardId: 'rew_coffee',
        rewardTitle: 'Artisan Matcha or Specialty Coffee',
        costGold: 60,
        redeemedAt: now.subtract(const Duration(days: 2)),
      ),
    );

    // --- Diary Days & Entries ---
    _diaryDays[todayKey] = DiaryDayRecord(
      dateKey: todayKey,
      mood: 4,
      energy: 4,
      sleepHours: 7.5,
      updatedAt: now,
    );

    _diaryEntries.addAll([
      DiaryEntry(
        id: _uuid.v4(),
        date: todayKey,
        entryType: DiaryEntryType.activity,
        content: 'Morning walk in the park & brewed pour-over coffee.',
        createdAt: now.subtract(const Duration(hours: 5)),
        deviceTag: 'mobile',
      ),
      DiaryEntry(
        id: _uuid.v4(),
        date: todayKey,
        entryType: DiaryEntryType.goodThing,
        content: 'Finished the pixel-art Status HUD cleanly without bugs.',
        createdAt: now.subtract(const Duration(hours: 2)),
        deviceTag: 'web',
      ),
      DiaryEntry(
        id: _uuid.v4(),
        date: todayKey,
        entryType: DiaryEntryType.goodThing,
        content: 'Slept a full 7.5 hours and woke up refreshed.',
        createdAt: now.subtract(const Duration(hours: 1)),
        deviceTag: 'web',
      ),
    ]);

    // --- Health: Vaccines, Health Records, Weight Logs ---
    const vacId = 'vac_tetanus_1';
    final boosterDate = DateTime(now.year, now.month, now.day).add(
      const Duration(days: 12),
    );
    _vaccines.addAll([
      VaccineRecord(
        id: vacId,
        vaccineName: 'Seasonal Flu Shot',
        doseNumber: 1,
        dateTaken: now.subtract(const Duration(days: 140)),
        nextDueDate: boosterDate,
        clinicNotes: 'Community Health Clinic — left arm, zero side effects.',
      ),
      VaccineRecord(
        id: 'vac_hepb_2',
        vaccineName: 'Hepatitis B',
        doseNumber: 3,
        dateTaken: now.subtract(const Duration(days: 420)),
        clinicNotes: 'Series complete.',
      ),
    ]);

    _healthRecords.addAll([
      HealthRecord(
        id: 'hr_checkup_1',
        title: 'Annual General Health Checkup',
        category: 'Checkup',
        recordDate: now.subtract(const Duration(days: 60)),
        notes: 'Blood pressure 116/74, Vitamin D normal, all markers healthy.',
      ),
      HealthRecord(
        id: 'hr_dental_1',
        title: 'Dental Scaling & Cleaning',
        category: 'Dental',
        recordDate: now.subtract(const Duration(days: 120)),
        notes: 'No cavities; recommended 6-month follow-up.',
      ),
    ]);

    _weightLogs.addAll([
      WeightSnapshot(
        id: _uuid.v4(),
        weightKg: 68.2,
        bodyFatPct: 19.9,
        loggedAt: now.subtract(const Duration(days: 24)),
      ),
      WeightSnapshot(
        id: _uuid.v4(),
        weightKg: 67.8,
        bodyFatPct: 19.6,
        loggedAt: now.subtract(const Duration(days: 18)),
      ),
      WeightSnapshot(
        id: _uuid.v4(),
        weightKg: 67.5,
        bodyFatPct: 19.3,
        loggedAt: now.subtract(const Duration(days: 12)),
      ),
      WeightSnapshot(
        id: _uuid.v4(),
        weightKg: 67.1,
        bodyFatPct: 19.1,
        loggedAt: now.subtract(const Duration(days: 6)),
      ),
      WeightSnapshot(
        id: _uuid.v4(),
        weightKg: 66.8,
        bodyFatPct: 18.9,
        loggedAt: now.subtract(const Duration(days: 3)),
      ),
      WeightSnapshot(
        id: _uuid.v4(),
        weightKg: 66.4,
        bodyFatPct: 18.8,
        loggedAt: now.subtract(const Duration(hours: 4)),
      ),
    ]);

    // --- Calendar Events (Appointments, Recurring Birthdays, Auto-Linked Vaccine Booster) ---
    _calendarEvents.addAll([
      CalendarEvent(
        id: 'vaccine_$vacId',
        title: 'Seasonal Flu Shot (Dose 2 Booster)',
        startAt: DateTime(boosterDate.year, boosterDate.month, boosterDate.day, 10, 0),
        eventType: CalendarEventType.vaccine,
        sourceId: vacId,
        notifyBeforeMins: 1440,
        colorHex: '#266F45',
      ),
      CalendarEvent(
        id: 'cal_appt_1',
        title: 'Coffee Catch-Up with Alex',
        startAt: DateTime(now.year, now.month, now.day, 15, 30),
        eventType: CalendarEventType.appointment,
        notifyBeforeMins: 60,
        colorHex: '#285896',
      ),
      CalendarEvent(
        id: 'cal_bday_1',
        title: "Mom's Birthday",
        startAt: DateTime(now.year, now.month, now.day).add(const Duration(days: 5)),
        eventType: CalendarEventType.birthday,
        isRecurringYearly: true,
        birthYear: 1971,
        notifyBeforeMins: 1440,
        colorHex: '#DBA027',
      ),
      CalendarEvent(
        id: 'cal_bday_self',
        title: 'My Birthday!',
        startAt: DateTime(1999, 7, 18, 9, 0),
        eventType: CalendarEventType.birthday,
        isRecurringYearly: true,
        birthYear: 1999,
        notifyBeforeMins: 1440,
        colorHex: '#A83A2D',
      ),
    ]);
  }

  final Uuid _uuid;
  late AdventurerProfile _profile;
  late Map<String, RpgStat> _stats;
  final List<LifeGoal> _goals = [];
  final List<RpgTask> _tasks = [];
  final List<TaskCompletionLog> _taskLogs = [];
  final List<ShopReward> _rewards = [];
  final List<RewardRedemption> _redemptions = [];
  final Map<String, DiaryDayRecord> _diaryDays = {};
  final List<DiaryEntry> _diaryEntries = [];
  final List<VaccineRecord> _vaccines = [];
  final List<HealthRecord> _healthRecords = [];
  final List<WeightSnapshot> _weightLogs = [];
  final List<CalendarEvent> _calendarEvents = [];

  final _profileController = StreamController<AdventurerProfile>.broadcast();
  final _statsController = StreamController<List<RpgStat>>.broadcast();
  final _goalsController = StreamController<List<LifeGoal>>.broadcast();
  final _tasksController = StreamController<List<RpgTask>>.broadcast();
  final _taskLogsController = StreamController<List<TaskCompletionLog>>.broadcast();
  final _rewardsController = StreamController<List<ShopReward>>.broadcast();
  final _redemptionsController = StreamController<List<RewardRedemption>>.broadcast();
  final _diaryDaysController = StreamController<Map<String, DiaryDayRecord>>.broadcast();
  final _diaryEntriesController = StreamController<List<DiaryEntry>>.broadcast();
  final _vaccinesController = StreamController<List<VaccineRecord>>.broadcast();
  final _healthRecordsController = StreamController<List<HealthRecord>>.broadcast();
  final _weightController = StreamController<List<WeightSnapshot>>.broadcast();
  final _calendarController = StreamController<List<CalendarEvent>>.broadcast();

  // --- Profile & Stats ---
  AdventurerProfile get currentProfile => _profile;

  List<RpgStat> get currentStats {
    final list = _stats.values.toList()
      ..sort((a, b) {
        final cmp = a.sortOrder.compareTo(b.sortOrder);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      });
    return list;
  }

  Stream<AdventurerProfile> watchProfile() async* {
    yield _profile;
    yield* _profileController.stream;
  }

  Stream<List<RpgStat>> watchStats() async* {
    yield currentStats;
    yield* _statsController.stream;
  }

  void ensureDisplayName(String displayName) {
    if (displayName.trim().isNotEmpty &&
        _profile.displayName == 'Tavern Adventurer' &&
        displayName.trim() != 'Tavern Adventurer') {
      _profile = _profile.copyWith(displayName: displayName.trim());
      _profileController.add(_profile);
    }
  }

  void updateProfile({
    String? displayName,
    DateTime? birthdate,
    String? avatarId,
    double? heightCm,
    double? targetWeightKg,
  }) {
    _profile = _profile.copyWith(
      displayName: displayName,
      birthdate: birthdate,
      avatarId: avatarId,
      heightCm: heightCm,
      targetWeightKg: targetWeightKg,
    );
    _profileController.add(_profile);
  }

  void awardProgress({
    int xpDelta = 0,
    int goldDelta = 0,
    int streakDelta = 0,
    String? statKey,
    int statXpDelta = 0,
  }) {
    if (xpDelta != 0 || goldDelta != 0 || streakDelta != 0) {
      _profile = _profile.copyWith(
        totalXp: (_profile.totalXp + xpDelta).clamp(0, 1 << 30),
        gold: (_profile.gold + goldDelta).clamp(0, 1 << 30),
        currentStreak: (_profile.currentStreak + streakDelta).clamp(0, 1 << 20),
      );
      _profileController.add(_profile);
    }

    if (statKey != null && statXpDelta != 0) {
      final upper = statKey.toUpperCase();
      final existing =
          _stats[upper] ??
          RpgStat(key: upper, label: upper, xp: 0, sortOrder: _stats.length);
      _stats[upper] = existing.copyWith(
        xp: (existing.xp + statXpDelta).clamp(0, 1 << 30),
      );
      _statsController.add(currentStats);
    }
  }

  void upsertStat({
    required String statKey,
    required String label,
    String? description,
  }) {
    final upper = statKey.trim().toUpperCase();
    if (upper.isEmpty) return;
    final existing = _stats[upper];
    if (existing != null) {
      _stats[upper] = existing.copyWith(
        label: label.trim(),
        description: description ?? existing.description,
      );
    } else {
      _stats[upper] = RpgStat(
        key: upper,
        label: label.trim(),
        xp: 0,
        description: (description?.trim().isNotEmpty == true)
            ? description!.trim()
            : 'Custom attribute',
        isDefault: false,
        sortOrder: _stats.length,
      );
    }
    _statsController.add(currentStats);
  }

  // --- Tasks, Goals & Reward Shop ---
  List<LifeGoal> get activeGoals =>
      _goals.where((g) => !g.isDeleted).toList(growable: false);
  List<RpgTask> get activeTasks =>
      _tasks.where((t) => !t.isDeleted).toList(growable: false);
  List<TaskCompletionLog> get allTaskLogs {
    final copy = List<TaskCompletionLog>.from(_taskLogs)
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return copy;
  }

  List<ShopReward> get activeRewards =>
      _rewards.where((r) => !r.isDeleted && r.isActive).toList(growable: false);
  List<RewardRedemption> get allRedemptions {
    final copy = List<RewardRedemption>.from(_redemptions)
      ..sort((a, b) => b.redeemedAt.compareTo(a.redeemedAt));
    return copy;
  }

  Stream<List<LifeGoal>> watchGoals() async* {
    yield activeGoals;
    yield* _goalsController.stream;
  }

  Stream<List<RpgTask>> watchTasks() async* {
    yield activeTasks;
    yield* _tasksController.stream;
  }

  Stream<List<TaskCompletionLog>> watchTaskLogs() async* {
    yield allTaskLogs;
    yield* _taskLogsController.stream;
  }

  Stream<List<ShopReward>> watchRewards() async* {
    yield activeRewards;
    yield* _rewardsController.stream;
  }

  Stream<List<RewardRedemption>> watchRedemptions() async* {
    yield allRedemptions;
    yield* _redemptionsController.stream;
  }

  LifeGoal saveGoal({
    String? id,
    required String title,
    required String description,
    DateTime? targetDate,
    GoalStatus status = GoalStatus.active,
    String colorHex = '#266F45',
  }) {
    final idx = id == null ? -1 : _goals.indexWhere((g) => g.id == id);
    if (idx >= 0) {
      final updated = _goals[idx].copyWith(
        title: title.trim(),
        description: description.trim(),
        targetDate: targetDate,
        clearTargetDate: targetDate == null,
        status: status,
        colorHex: colorHex,
      );
      _goals[idx] = updated;
      _goalsController.add(activeGoals);
      return updated;
    }
    final created = LifeGoal(
      id: id ?? _uuid.v4(),
      title: title.trim(),
      description: description.trim(),
      targetDate: targetDate,
      status: status,
      colorHex: colorHex,
      createdAt: DateTime.now(),
    );
    _goals.insert(0, created);
    _goalsController.add(activeGoals);
    return created;
  }

  void softDeleteGoal(String goalId) {
    final idx = _goals.indexWhere((g) => g.id == goalId);
    if (idx >= 0) {
      _goals[idx] = _goals[idx].copyWith(deletedAt: DateTime.now());
      _goalsController.add(activeGoals);
    }
  }

  RpgTask createTask({
    required String title,
    required TaskType taskType,
    required int difficulty,
    required String statKey,
    String? goalId,
    String? parentTaskId,
    DateTime? dueDate,
  }) {
    final grant = RpgEngine.taskRewardForDifficulty(difficulty);
    final task = RpgTask(
      id: _uuid.v4(),
      title: title.trim(),
      taskType: taskType,
      goalId: goalId,
      parentTaskId: parentTaskId,
      difficulty: difficulty.clamp(1, 5),
      statKey: statKey.toUpperCase(),
      xpReward: grant.xp,
      goldReward: grant.gold,
      dueDate: dueDate,
      recurrenceRule: taskType == TaskType.daily ? 'daily' : null,
      isCompleted: false,
      updatedAt: DateTime.now(),
    );
    _tasks.insert(0, task);
    _tasksController.add(activeTasks);
    return task;
  }

  void softDeleteTask(String taskId) {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx >= 0) {
      _tasks[idx] = _tasks[idx].copyWith(deletedAt: DateTime.now());
      _tasksController.add(activeTasks);
    }
  }

  /// Cross-module automation: Completing a task logs `task_logs`, increments
  /// `total_xp` / `stats/{stat_key}` / `gold`, and shows in Diary & Calendar!
  TaskCompletionLog? completeTask(String taskId) {
    final idx = _tasks.indexWhere((t) => t.id == taskId && !t.isDeleted);
    if (idx < 0) return null;
    final task = _tasks[idx];
    final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (task.isCompletedOn(todayKey)) return null;

    final updatedTask = task.taskType == TaskType.daily
        ? task.copyWith(
            lastCompletedDate: todayKey,
            streakCount: task.streakCount + 1,
            updatedAt: DateTime.now(),
          )
        : task.copyWith(
            isCompleted: true,
            lastCompletedDate: todayKey,
            updatedAt: DateTime.now(),
          );
    _tasks[idx] = updatedTask;

    final log = TaskCompletionLog(
      id: _uuid.v4(),
      taskId: task.id,
      taskTitle: task.title,
      statKey: task.statKey,
      completedDate: todayKey,
      completedAt: DateTime.now(),
      xpAwarded: task.xpReward,
      goldAwarded: task.goldReward,
    );
    _taskLogs.insert(0, log);

    awardProgress(
      xpDelta: task.xpReward,
      goldDelta: task.goldReward,
      statKey: task.statKey,
      statXpDelta: task.xpReward,
    );

    _tasksController.add(activeTasks);
    _taskLogsController.add(allTaskLogs);
    return log;
  }

  ShopReward saveReward({
    String? id,
    required String title,
    required int costGold,
    String iconId = 'coin',
    String description = '',
  }) {
    final idx = id == null ? -1 : _rewards.indexWhere((r) => r.id == id);
    if (idx >= 0) {
      final updated = _rewards[idx].copyWith(
        title: title.trim(),
        costGold: costGold,
        iconId: iconId,
        description: description.trim(),
      );
      _rewards[idx] = updated;
      _rewardsController.add(activeRewards);
      return updated;
    }
    final created = ShopReward(
      id: id ?? _uuid.v4(),
      title: title.trim(),
      costGold: costGold,
      iconId: iconId,
      description: description.trim(),
    );
    _rewards.insert(0, created);
    _rewardsController.add(activeRewards);
    return created;
  }

  void softDeleteReward(String rewardId) {
    final idx = _rewards.indexWhere((r) => r.id == rewardId);
    if (idx >= 0) {
      _rewards[idx] = _rewards[idx].copyWith(deletedAt: DateTime.now());
      _rewardsController.add(activeRewards);
    }
  }

  RewardRedemption? redeemReward(String rewardId) {
    final reward = _rewards.cast<ShopReward?>().firstWhere(
      (r) => r != null && r.id == rewardId && !r.isDeleted,
      orElse: () => null,
    );
    if (reward == null) return null;
    if (_profile.gold < reward.costGold) return null;

    awardProgress(goldDelta: -reward.costGold);
    final receipt = RewardRedemption(
      id: _uuid.v4(),
      rewardId: reward.id,
      rewardTitle: reward.title,
      costGold: reward.costGold,
      redeemedAt: DateTime.now(),
    );
    _redemptions.insert(0, receipt);
    _redemptionsController.add(allRedemptions);
    return receipt;
  }

  // --- Diary (Daily Status + Conflict-Proof Entries + Daily WIS Bonus Cap) ---
  Stream<DailyMoodSnapshot?> watchMood(String dateKey) async* {
    yield _toMoodSnapshot(_diaryDays[dateKey]);
    yield* _diaryDaysController.stream.map((all) => _toMoodSnapshot(all[dateKey]));
  }

  Stream<DiaryDayRecord> watchDiaryDay(String dateKey) async* {
    yield _diaryDays[dateKey] ?? DiaryDayRecord(dateKey: dateKey);
    yield* _diaryDaysController.stream.map(
      (all) => all[dateKey] ?? DiaryDayRecord(dateKey: dateKey),
    );
  }

  Stream<List<DiaryEntry>> watchAllDiaryEntries() async* {
    yield _diaryEntries.where((e) => !e.isDeleted).toList(growable: false);
    yield* _diaryEntriesController.stream;
  }

  DailyMoodSnapshot? _toMoodSnapshot(DiaryDayRecord? rec) {
    if (rec == null) return null;
    return DailyMoodSnapshot(
      dateKey: rec.dateKey,
      mood: rec.mood,
      energy: rec.energy,
      sleepHours: rec.sleepHours,
      updatedAt: rec.updatedAt,
    );
  }

  void logTodayMood({
    required String dateKey,
    int? mood,
    int? energy,
    double? sleepHours,
    bool awardBonusXp = false,
  }) {
    final prev = _diaryDays[dateKey];
    final hadMoodBefore =
        prev != null &&
        (prev.mood != null || prev.energy != null || prev.sleepHours != null);
    final updated = (prev ?? DiaryDayRecord(dateKey: dateKey)).copyWith(
      mood: mood,
      energy: energy,
      sleepHours: sleepHours,
      updatedAt: DateTime.now(),
    );
    _diaryDays[dateKey] = updated;
    _diaryDaysController.add(Map<String, DiaryDayRecord>.unmodifiable(_diaryDays));

    if (awardBonusXp && !hadMoodBefore) {
      awardProgress(
        xpDelta: RpgEngine.moodCheckInVitXp,
        goldDelta: RpgEngine.moodCheckInGold,
        statKey: 'VIT',
        statXpDelta: RpgEngine.moodCheckInVitXp,
      );
    }
  }

  /// Appends a UUID diary entry and checks daily WIS bonus caps.
  /// Returns `(xpAwarded, goldAwarded)` if a daily bonus unlocked.
  (int, int)? addDiaryEntry({
    required String dateKey,
    required DiaryEntryType entryType,
    required String content,
    ReviewSection? reviewSection,
  }) {
    final entry = DiaryEntry(
      id: _uuid.v4(),
      date: dateKey,
      entryType: entryType,
      content: content.trim(),
      reviewSection: reviewSection,
      createdAt: DateTime.now(),
      deviceTag: currentDeviceTag(),
    );
    _diaryEntries.add(entry);
    _diaryEntriesController.add(
      _diaryEntries.where((e) => !e.isDeleted).toList(growable: false),
    );

    final day = _diaryDays[dateKey] ?? DiaryDayRecord(dateKey: dateKey);

    if (entryType == DiaryEntryType.goodThing && !day.goodThingsBonusClaimed) {
      final goodCount = _diaryEntries
          .where(
            (e) =>
                !e.isDeleted &&
                e.date == dateKey &&
                e.entryType == DiaryEntryType.goodThing,
          )
          .length;
      if (goodCount >= 3) {
        _diaryDays[dateKey] = day.copyWith(
          goodThingsBonusClaimed: true,
          updatedAt: DateTime.now(),
        );
        _diaryDaysController.add(
          Map<String, DiaryDayRecord>.unmodifiable(_diaryDays),
        );
        awardProgress(
          xpDelta: RpgEngine.goodThingsDailyWisXp,
          goldDelta: RpgEngine.goodThingsDailyGold,
          statKey: 'WIS',
          statXpDelta: RpgEngine.goodThingsDailyWisXp,
        );
        return (RpgEngine.goodThingsDailyWisXp, RpgEngine.goodThingsDailyGold);
      }
    }

    if (entryType == DiaryEntryType.review && !day.reviewBonusClaimed) {
      _diaryDays[dateKey] = day.copyWith(
        reviewBonusClaimed: true,
        updatedAt: DateTime.now(),
      );
      _diaryDaysController.add(
        Map<String, DiaryDayRecord>.unmodifiable(_diaryDays),
      );
      awardProgress(
        xpDelta: RpgEngine.dailyReviewWisXp,
        goldDelta: RpgEngine.dailyReviewGold,
        statKey: 'WIS',
        statXpDelta: RpgEngine.dailyReviewWisXp,
      );
      return (RpgEngine.dailyReviewWisXp, RpgEngine.dailyReviewGold);
    }

    return null;
  }

  void softDeleteDiaryEntry(String entryId) {
    final idx = _diaryEntries.indexWhere((e) => e.id == entryId);
    if (idx >= 0) {
      _diaryEntries[idx] = _diaryEntries[idx].copyWith(
        deletedAt: DateTime.now(),
      );
      _diaryEntriesController.add(
        _diaryEntries.where((e) => !e.isDeleted).toList(growable: false),
      );
    }
  }

  // --- Health (Vaccines + Auto Calendar Booster, Health Records, Weight Logs) ---
  List<VaccineRecord> get activeVaccines =>
      _vaccines.where((v) => !v.isDeleted).toList(growable: false);
  List<HealthRecord> get activeHealthRecords =>
      _healthRecords.where((h) => !h.isDeleted).toList(growable: false);
  List<WeightSnapshot> get allWeightLogs {
    final sorted = List<WeightSnapshot>.from(_weightLogs)
      ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    return sorted;
  }

  WeightSnapshot? get latestWeight =>
      allWeightLogs.isEmpty ? null : allWeightLogs.first;

  Stream<List<VaccineRecord>> watchVaccines() async* {
    yield activeVaccines;
    yield* _vaccinesController.stream;
  }

  Stream<List<HealthRecord>> watchHealthRecords() async* {
    yield activeHealthRecords;
    yield* _healthRecordsController.stream;
  }

  Stream<WeightSnapshot?> watchLatestWeight() async* {
    yield latestWeight;
    yield* _weightController.stream.map((_) => latestWeight);
  }

  Stream<List<WeightSnapshot>> watchAllWeightLogs() async* {
    yield allWeightLogs;
    yield* _weightController.stream;
  }

  VaccineRecord saveVaccine({
    String? id,
    required String vaccineName,
    required int doseNumber,
    required DateTime dateTaken,
    DateTime? nextDueDate,
    String clinicNotes = '',
    String? driveFileId,
  }) {
    final recordId = id ?? _uuid.v4();
    final idx = _vaccines.indexWhere((v) => v.id == recordId);
    final record = VaccineRecord(
      id: recordId,
      vaccineName: vaccineName.trim(),
      doseNumber: doseNumber,
      dateTaken: dateTaken,
      nextDueDate: nextDueDate,
      clinicNotes: clinicNotes.trim(),
      driveFileId: driveFileId,
    );
    if (idx >= 0) {
      _vaccines[idx] = record;
    } else {
      _vaccines.insert(0, record);
    }
    _vaccinesController.add(activeVaccines);

    // Cross-module automation: sync booster due date to Calendar!
    final calId = 'vaccine_$recordId';
    if (nextDueDate != null) {
      saveCalendarEvent(
        id: calId,
        title: '${record.vaccineName} (Dose ${record.doseNumber + 1} Booster)',
        startAt: DateTime(
          nextDueDate.year,
          nextDueDate.month,
          nextDueDate.day,
          9,
          0,
        ),
        eventType: CalendarEventType.vaccine,
        sourceId: recordId,
        notifyBeforeMins: 1440,
        colorHex: '#266F45',
      );
    } else {
      softDeleteCalendarEvent(calId);
    }
    return record;
  }

  void softDeleteVaccine(String id) {
    final idx = _vaccines.indexWhere((v) => v.id == id);
    if (idx >= 0) {
      _vaccines[idx] = _vaccines[idx].copyWith(deletedAt: DateTime.now());
      _vaccinesController.add(activeVaccines);
      softDeleteCalendarEvent('vaccine_$id');
    }
  }

  HealthRecord saveHealthRecord({
    String? id,
    required String title,
    required String category,
    required DateTime recordDate,
    String notes = '',
    String? driveFileId,
  }) {
    final recordId = id ?? _uuid.v4();
    final idx = _healthRecords.indexWhere((h) => h.id == recordId);
    final record = HealthRecord(
      id: recordId,
      title: title.trim(),
      category: category,
      recordDate: recordDate,
      notes: notes.trim(),
      driveFileId: driveFileId,
    );
    if (idx >= 0) {
      _healthRecords[idx] = record;
    } else {
      _healthRecords.insert(0, record);
    }
    _healthRecordsController.add(activeHealthRecords);
    return record;
  }

  void softDeleteHealthRecord(String id) {
    final idx = _healthRecords.indexWhere((h) => h.id == id);
    if (idx >= 0) {
      _healthRecords[idx] = _healthRecords[idx].copyWith(
        deletedAt: DateTime.now(),
      );
      _healthRecordsController.add(activeHealthRecords);
    }
  }

  WeightSnapshot logWeight({
    required double weightKg,
    double? bodyFatPct,
  }) {
    final entry = WeightSnapshot(
      id: _uuid.v4(),
      weightKg: weightKg,
      bodyFatPct: bodyFatPct,
      loggedAt: DateTime.now(),
    );
    _weightLogs.add(entry);
    _weightController.add(allWeightLogs);

    awardProgress(
      xpDelta: RpgEngine.weightLogVitXp,
      goldDelta: RpgEngine.weightLogGold,
      statKey: 'VIT',
      statXpDelta: RpgEngine.weightLogVitXp,
    );
    return entry;
  }

  // --- Calendar Events ---
  List<CalendarEvent> get activeCalendarEvents =>
      _calendarEvents.where((e) => !e.isDeleted).toList(growable: false);

  Stream<List<CalendarEvent>> watchCalendarEvents() async* {
    yield activeCalendarEvents;
    yield* _calendarController.stream;
  }

  CalendarEvent saveCalendarEvent({
    String? id,
    required String title,
    required DateTime startAt,
    DateTime? endAt,
    required CalendarEventType eventType,
    bool isRecurringYearly = false,
    int? birthYear,
    int? notifyBeforeMins,
    String? sourceId,
    String colorHex = '#285896',
  }) {
    final eventId = id ?? _uuid.v4();
    final idx = _calendarEvents.indexWhere((e) => e.id == eventId);
    final event = CalendarEvent(
      id: eventId,
      title: title.trim(),
      startAt: startAt,
      endAt: endAt,
      eventType: eventType,
      isRecurringYearly:
          isRecurringYearly || eventType == CalendarEventType.birthday,
      birthYear: birthYear,
      notifyBeforeMins: notifyBeforeMins,
      sourceId: sourceId,
      colorHex: colorHex,
    );
    if (idx >= 0) {
      _calendarEvents[idx] = event;
    } else {
      _calendarEvents.add(event);
    }
    _calendarController.add(activeCalendarEvents);
    return event;
  }

  void softDeleteCalendarEvent(String id) {
    final idx = _calendarEvents.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      _calendarEvents[idx] = _calendarEvents[idx].copyWith(
        deletedAt: DateTime.now(),
      );
      _calendarController.add(activeCalendarEvents);
    }
  }

  void dispose() {
    _profileController.close();
    _statsController.close();
    _goalsController.close();
    _tasksController.close();
    _taskLogsController.close();
    _rewardsController.close();
    _redemptionsController.close();
    _diaryDaysController.close();
    _diaryEntriesController.close();
    _vaccinesController.close();
    _healthRecordsController.close();
    _weightController.close();
    _calendarController.close();
  }
}

final demoDataStoreProvider = Provider<DemoDataStore>((ref) {
  final store = DemoDataStore();
  ref.onDispose(store.dispose);
  return store;
});
