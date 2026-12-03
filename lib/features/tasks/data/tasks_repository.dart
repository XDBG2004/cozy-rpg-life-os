import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/rpg_engine/rpg_engine.dart';
import '../../../core/services/demo_data_store.dart';
import '../../../core/services/firestore_safety.dart';
import '../domain/task_models.dart';

/// Data layer contract for Daily Tasks, Big Tasks + Sub-tasks, Long-Term Goals,
/// and the Gold Bonus Reward Shop.
abstract interface class TasksRepository {
  Stream<List<LifeGoal>> watchGoals(String uid);
  Stream<List<RpgTask>> watchTasks(String uid);
  Stream<List<TaskCompletionLog>> watchTaskLogs(String uid);
  Stream<List<ShopReward>> watchRewards(String uid);
  Stream<List<RewardRedemption>> watchRedemptions(String uid);

  Future<void> saveGoal(
    String uid, {
    String? id,
    required String title,
    required String description,
    DateTime? targetDate,
    GoalStatus status = GoalStatus.active,
    String colorHex = '#266F45',
  });

  Future<void> deleteGoal(String uid, String goalId);

  Future<void> createTask(
    String uid, {
    required String title,
    required TaskType taskType,
    required int difficulty,
    required String statKey,
    String? goalId,
    String? parentTaskId,
    DateTime? dueDate,
  });

  Future<void> deleteTask(String uid, String taskId);

  /// Completes a task/sub-task, writes an append-only UUID `task_logs` doc,
  /// and atomically increments `total_xp`, `gold`, and `stats/{stat_key}.xp`.
  Future<TaskCompletionLog?> completeTask(String uid, RpgTask task);

  Future<void> saveReward(
    String uid, {
    String? id,
    required String title,
    required int costGold,
    String iconId = 'coin',
    String description = '',
  });

  Future<void> deleteReward(String uid, String rewardId);

  /// Atomically deducts Gold (`FieldValue.increment(-cost)`) and logs an
  /// append-only UUID receipt in `reward_redemptions/{id}`.
  Future<RewardRedemption?> redeemReward(
    String uid, {
    required ShopReward reward,
    required int currentGold,
  });
}

class FirestoreTasksRepository implements TasksRepository {
  FirestoreTasksRepository({FirebaseFirestore? firestore, Uuid? uuid})
    : _firestoreOverride = firestore,
      _uuid = uuid ?? const Uuid();

  final FirebaseFirestore? _firestoreOverride;
  final Uuid _uuid;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Stream<List<LifeGoal>> watchGoals(String uid) {
    return _db
        .collection(FirestorePaths.goals(uid))
        .orderBy('created_at', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => LifeGoal.fromFirestore(d.id, d.data()))
              .where((g) => !g.isDeleted)
              .toList(growable: false),
        );
  }

  @override
  Stream<List<RpgTask>> watchTasks(String uid) {
    return _db
        .collection(FirestorePaths.tasks(uid))
        .orderBy('updated_at', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => RpgTask.fromFirestore(d.id, d.data()))
              .where((t) => !t.isDeleted)
              .toList(growable: false),
        );
  }

  @override
  Stream<List<TaskCompletionLog>> watchTaskLogs(String uid) {
    return _db
        .collection(FirestorePaths.taskLogs(uid))
        .orderBy('completed_at', descending: true)
        .limit(200)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => TaskCompletionLog.fromFirestore(d.id, d.data()))
              .toList(growable: false),
        );
  }

  @override
  Stream<List<ShopReward>> watchRewards(String uid) {
    return _db.collection(FirestorePaths.rewardShop(uid)).snapshots().map(
      (snap) => snap.docs
          .map((d) => ShopReward.fromFirestore(d.id, d.data()))
          .where((r) => !r.isDeleted && r.isActive)
          .toList(growable: false),
    );
  }

  @override
  Stream<List<RewardRedemption>> watchRedemptions(String uid) {
    return _db
        .collection(FirestorePaths.rewardRedemptions(uid))
        .orderBy('redeemed_at', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => RewardRedemption.fromFirestore(d.id, d.data()))
              .toList(growable: false),
        );
  }

  @override
  Future<void> saveGoal(
    String uid, {
    String? id,
    required String title,
    required String description,
    DateTime? targetDate,
    GoalStatus status = GoalStatus.active,
    String colorHex = '#266F45',
  }) async {
    final docId = id ?? _uuid.v4();
    final map = <String, dynamic>{
      'title': title.trim(),
      'description': description.trim(),
      if (targetDate != null) 'target_date': targetDate.toIso8601String(),
      'status': status.name,
      'color_hex': colorHex,
      if (id == null) 'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
    await _db
        .collection(FirestorePaths.goals(uid))
        .doc(docId)
        .set(FirestoreSafety.sanitizeMap(map), SetOptions(merge: true));
  }

  @override
  Future<void> deleteGoal(String uid, String goalId) async {
    await _db
        .collection(FirestorePaths.goals(uid))
        .doc(goalId)
        .set(FirestoreSafety.softDeletePatch(), SetOptions(merge: true));
  }

  @override
  Future<void> createTask(
    String uid, {
    required String title,
    required TaskType taskType,
    required int difficulty,
    required String statKey,
    String? goalId,
    String? parentTaskId,
    DateTime? dueDate,
  }) async {
    final grant = RpgEngine.taskRewardForDifficulty(difficulty);
    final taskId = _uuid.v4();
    final task = RpgTask(
      id: taskId,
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

    await _db.collection(FirestorePaths.tasks(uid)).doc(taskId).set(
      FirestoreSafety.sanitizeMap({
        ...task.toFirestoreMap(),
        'updated_at': FieldValue.serverTimestamp(),
      }),
    );
  }

  @override
  Future<void> deleteTask(String uid, String taskId) async {
    await _db
        .collection(FirestorePaths.tasks(uid))
        .doc(taskId)
        .set(FirestoreSafety.softDeletePatch(), SetOptions(merge: true));
  }

  @override
  Future<TaskCompletionLog?> completeTask(String uid, RpgTask task) async {
    final now = DateTime.now();
    final todayKey = DateFormat('yyyy-MM-dd').format(now);
    if (task.isCompletedOn(todayKey)) return null;

    final batch = _db.batch();
    final taskRef = _db.collection(FirestorePaths.tasks(uid)).doc(task.id);
    if (task.taskType == TaskType.daily) {
      batch.set(
        taskRef,
        FirestoreSafety.sanitizeMap({
          'last_completed_date': todayKey,
          'streak_count': FieldValue.increment(1),
          'updated_at': FieldValue.serverTimestamp(),
        }),
        SetOptions(merge: true),
      );
    } else {
      batch.set(
        taskRef,
        FirestoreSafety.sanitizeMap({
          'is_completed': true,
          'last_completed_date': todayKey,
          'updated_at': FieldValue.serverTimestamp(),
        }),
        SetOptions(merge: true),
      );
    }

    // Append-only UUID task_logs entry
    final logId = _uuid.v4();
    batch.set(
      _db.collection(FirestorePaths.taskLogs(uid)).doc(logId),
      FirestoreSafety.sanitizeMap({
        'task_id': task.id,
        'task_title': task.title,
        'stat_key': task.statKey,
        'completed_date': todayKey,
        'completed_at': FieldValue.serverTimestamp(),
        'xp_awarded': task.xpReward,
        'gold_awarded': task.goldReward,
      }),
    );

    // Atomic XP / Gold / Stat increments
    batch.set(
      _db.doc(FirestorePaths.profileMain(uid)),
      FirestoreSafety.atomicIncrements({
        'total_xp': task.xpReward,
        'gold': task.goldReward,
      }),
      SetOptions(merge: true),
    );
    batch.set(
      _db.doc(FirestorePaths.stat(uid, task.statKey)),
      FirestoreSafety.atomicIncrements({'xp': task.xpReward}),
      SetOptions(merge: true),
    );

    await batch.commit();
    return TaskCompletionLog(
      id: logId,
      taskId: task.id,
      taskTitle: task.title,
      statKey: task.statKey,
      completedDate: todayKey,
      completedAt: now,
      xpAwarded: task.xpReward,
      goldAwarded: task.goldReward,
    );
  }

  @override
  Future<void> saveReward(
    String uid, {
    String? id,
    required String title,
    required int costGold,
    String iconId = 'coin',
    String description = '',
  }) async {
    final docId = id ?? _uuid.v4();
    await _db.collection(FirestorePaths.rewardShop(uid)).doc(docId).set(
      FirestoreSafety.sanitizeMap({
        'title': title.trim(),
        'cost_gold': costGold,
        'icon_id': iconId,
        'description': description.trim(),
        'is_active': true,
        'updated_at': FieldValue.serverTimestamp(),
      }),
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> deleteReward(String uid, String rewardId) async {
    await _db
        .collection(FirestorePaths.rewardShop(uid))
        .doc(rewardId)
        .set(FirestoreSafety.softDeletePatch(), SetOptions(merge: true));
  }

  @override
  Future<RewardRedemption?> redeemReward(
    String uid, {
    required ShopReward reward,
    required int currentGold,
  }) async {
    if (currentGold < reward.costGold) return null;

    final now = DateTime.now();
    final redemptionId = _uuid.v4();
    final batch = _db.batch();

    batch.set(
      _db.doc(FirestorePaths.profileMain(uid)),
      FirestoreSafety.atomicIncrements({'gold': -reward.costGold}),
      SetOptions(merge: true),
    );
    batch.set(
      _db.collection(FirestorePaths.rewardRedemptions(uid)).doc(redemptionId),
      FirestoreSafety.sanitizeMap({
        'reward_id': reward.id,
        'reward_title': reward.title,
        'cost_gold': reward.costGold,
        'redeemed_at': FieldValue.serverTimestamp(),
      }),
    );

    await batch.commit();
    return RewardRedemption(
      id: redemptionId,
      rewardId: reward.id,
      rewardTitle: reward.title,
      costGold: reward.costGold,
      redeemedAt: now,
    );
  }
}

class DemoTasksRepository implements TasksRepository {
  DemoTasksRepository(this._store);

  final DemoDataStore _store;

  @override
  Stream<List<LifeGoal>> watchGoals(String uid) => _store.watchGoals();

  @override
  Stream<List<RpgTask>> watchTasks(String uid) => _store.watchTasks();

  @override
  Stream<List<TaskCompletionLog>> watchTaskLogs(String uid) =>
      _store.watchTaskLogs();

  @override
  Stream<List<ShopReward>> watchRewards(String uid) => _store.watchRewards();

  @override
  Stream<List<RewardRedemption>> watchRedemptions(String uid) =>
      _store.watchRedemptions();

  @override
  Future<void> saveGoal(
    String uid, {
    String? id,
    required String title,
    required String description,
    DateTime? targetDate,
    GoalStatus status = GoalStatus.active,
    String colorHex = '#266F45',
  }) async {
    _store.saveGoal(
      id: id,
      title: title,
      description: description,
      targetDate: targetDate,
      status: status,
      colorHex: colorHex,
    );
  }

  @override
  Future<void> deleteGoal(String uid, String goalId) async {
    _store.softDeleteGoal(goalId);
  }

  @override
  Future<void> createTask(
    String uid, {
    required String title,
    required TaskType taskType,
    required int difficulty,
    required String statKey,
    String? goalId,
    String? parentTaskId,
    DateTime? dueDate,
  }) async {
    _store.createTask(
      title: title,
      taskType: taskType,
      difficulty: difficulty,
      statKey: statKey,
      goalId: goalId,
      parentTaskId: parentTaskId,
      dueDate: dueDate,
    );
  }

  @override
  Future<void> deleteTask(String uid, String taskId) async {
    _store.softDeleteTask(taskId);
  }

  @override
  Future<TaskCompletionLog?> completeTask(String uid, RpgTask task) async {
    return _store.completeTask(task.id);
  }

  @override
  Future<void> saveReward(
    String uid, {
    String? id,
    required String title,
    required int costGold,
    String iconId = 'coin',
    String description = '',
  }) async {
    _store.saveReward(
      id: id,
      title: title,
      costGold: costGold,
      iconId: iconId,
      description: description,
    );
  }

  @override
  Future<void> deleteReward(String uid, String rewardId) async {
    _store.softDeleteReward(rewardId);
  }

  @override
  Future<RewardRedemption?> redeemReward(
    String uid, {
    required ShopReward reward,
    required int currentGold,
  }) async {
    return _store.redeemReward(reward.id);
  }
}
