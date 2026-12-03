import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

enum TaskType { daily, oneOff, big }

enum GoalStatus { active, completed, archived }

/// Long-term Goal / Aim mapped to `users/{uid}/goals/{goal_id}`.
@immutable
class LifeGoal {
  const LifeGoal({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.colorHex,
    required this.createdAt,
    this.targetDate,
    this.deletedAt,
  });

  final String id;
  final String title;
  final String description;
  final DateTime? targetDate;
  final GoalStatus status;
  final String colorHex;
  final DateTime createdAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  LifeGoal copyWith({
    String? title,
    String? description,
    DateTime? targetDate,
    bool clearTargetDate = false,
    GoalStatus? status,
    String? colorHex,
    DateTime? deletedAt,
  }) {
    return LifeGoal(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
      status: status ?? this.status,
      colorHex: colorHex ?? this.colorHex,
      createdAt: createdAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  factory LifeGoal.fromFirestore(String id, Map<String, dynamic> map) {
    return LifeGoal(
      id: id,
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      targetDate: _parseDate(map['target_date']),
      status: _parseGoalStatus(map['status'] as String?),
      colorHex: (map['color_hex'] as String?) ?? '#266F45',
      createdAt: _parseDate(map['created_at']) ?? DateTime.now(),
      deletedAt: _parseDate(map['deleted_at']),
    );
  }

  Map<String, dynamic> toFirestoreMap() => <String, dynamic>{
    'title': title,
    'description': description,
    if (targetDate != null) 'target_date': targetDate!.toIso8601String(),
    'status': status.name,
    'color_hex': colorHex,
  };
}

/// Daily Task, One-Off Task, Big Task, or Sub-task mapped to `users/{uid}/tasks/{task_id}`.
@immutable
class RpgTask {
  const RpgTask({
    required this.id,
    required this.title,
    required this.taskType,
    required this.difficulty,
    required this.statKey,
    required this.xpReward,
    required this.goldReward,
    required this.isCompleted,
    required this.updatedAt,
    this.goalId,
    this.parentTaskId,
    this.dueDate,
    this.recurrenceRule,
    this.streakCount = 0,
    this.lastCompletedDate,
    this.deletedAt,
  });

  final String id;
  final String title;
  final TaskType taskType;
  final String? goalId;
  final String? parentTaskId;
  final int difficulty; // 1..5
  final String statKey; // VIT | WIS | INT | STR | custom
  final int xpReward;
  final int goldReward;
  final DateTime? dueDate;
  final String? recurrenceRule;
  final bool isCompleted;
  final int streakCount;
  final String? lastCompletedDate; // YYYY-MM-DD
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;
  bool get isSubTask => parentTaskId != null && parentTaskId!.isNotEmpty;

  bool isCompletedOn(String yyyyMmDd) {
    if (taskType == TaskType.daily) {
      return lastCompletedDate == yyyyMmDd;
    }
    return isCompleted;
  }

  RpgTask copyWith({
    String? title,
    TaskType? taskType,
    String? goalId,
    bool clearGoalId = false,
    String? parentTaskId,
    int? difficulty,
    String? statKey,
    int? xpReward,
    int? goldReward,
    DateTime? dueDate,
    bool clearDueDate = false,
    String? recurrenceRule,
    bool? isCompleted,
    int? streakCount,
    String? lastCompletedDate,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) {
    return RpgTask(
      id: id,
      title: title ?? this.title,
      taskType: taskType ?? this.taskType,
      goalId: clearGoalId ? null : (goalId ?? this.goalId),
      parentTaskId: parentTaskId ?? this.parentTaskId,
      difficulty: difficulty ?? this.difficulty,
      statKey: statKey ?? this.statKey,
      xpReward: xpReward ?? this.xpReward,
      goldReward: goldReward ?? this.goldReward,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      recurrenceRule: recurrenceRule ?? this.recurrenceRule,
      isCompleted: isCompleted ?? this.isCompleted,
      streakCount: streakCount ?? this.streakCount,
      lastCompletedDate: lastCompletedDate ?? this.lastCompletedDate,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  factory RpgTask.fromFirestore(String id, Map<String, dynamic> map) {
    return RpgTask(
      id: id,
      title: (map['title'] as String?) ?? '',
      taskType: _parseTaskType(map['task_type'] as String?),
      goalId: map['goal_id'] as String?,
      parentTaskId: map['parent_task_id'] as String?,
      difficulty: (map['difficulty'] as num?)?.toInt() ?? 2,
      statKey: ((map['stat_key'] as String?) ?? 'INT').toUpperCase(),
      xpReward: (map['xp_reward'] as num?)?.toInt() ?? 30,
      goldReward: (map['gold_reward'] as num?)?.toInt() ?? 20,
      dueDate: _parseDate(map['due_date']),
      recurrenceRule: map['recurrence_rule'] as String?,
      isCompleted: map['is_completed'] == true,
      streakCount: (map['streak_count'] as num?)?.toInt() ?? 0,
      lastCompletedDate: map['last_completed_date'] as String?,
      updatedAt: _parseDate(map['updated_at']) ?? DateTime.now(),
      deletedAt: _parseDate(map['deleted_at']),
    );
  }

  Map<String, dynamic> toFirestoreMap() => <String, dynamic>{
    'title': title,
    'task_type': switch (taskType) {
      TaskType.daily => 'daily',
      TaskType.oneOff => 'one_off',
      TaskType.big => 'big',
    },
    'goal_id': ?goalId,
    'parent_task_id': ?parentTaskId,
    'difficulty': difficulty.clamp(1, 5),
    'stat_key': statKey.toUpperCase(),
    'xp_reward': xpReward,
    'gold_reward': goldReward,
    if (dueDate != null) 'due_date': dueDate!.toIso8601String(),
    'recurrence_rule': ?recurrenceRule,
    'is_completed': isCompleted,
    'streak_count': streakCount,
    'last_completed_date': ?lastCompletedDate,
  };
}

/// Append-only UUID completion record mapped to `users/{uid}/task_logs/{log_id}`.
/// Automatically pulled by Diary -> Completed Tasks and Calendar -> Timeline.
@immutable
class TaskCompletionLog {
  const TaskCompletionLog({
    required this.id,
    required this.taskId,
    required this.taskTitle,
    required this.completedDate,
    required this.completedAt,
    required this.xpAwarded,
    required this.goldAwarded,
    this.statKey = 'INT',
  });

  final String id;
  final String taskId;
  final String taskTitle;
  final String completedDate; // YYYY-MM-DD
  final DateTime completedAt;
  final int xpAwarded;
  final int goldAwarded;
  final String statKey;

  factory TaskCompletionLog.fromFirestore(String id, Map<String, dynamic> map) {
    return TaskCompletionLog(
      id: id,
      taskId: (map['task_id'] as String?) ?? '',
      taskTitle: (map['task_title'] as String?) ?? '',
      completedDate: (map['completed_date'] as String?) ?? '',
      completedAt: _parseDate(map['completed_at']) ?? DateTime.now(),
      xpAwarded: (map['xp_awarded'] as num?)?.toInt() ?? 0,
      goldAwarded: (map['gold_awarded'] as num?)?.toInt() ?? 0,
      statKey: ((map['stat_key'] as String?) ?? 'INT').toUpperCase(),
    );
  }
}

/// Real-life bonus reward item mapped to `users/{uid}/reward_shop/{reward_id}`.
@immutable
class ShopReward {
  const ShopReward({
    required this.id,
    required this.title,
    required this.costGold,
    required this.iconId,
    this.description = '',
    this.isActive = true,
    this.deletedAt,
  });

  final String id;
  final String title;
  final int costGold;
  final String iconId;
  final String description;
  final bool isActive;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  ShopReward copyWith({
    String? title,
    int? costGold,
    String? iconId,
    String? description,
    bool? isActive,
    DateTime? deletedAt,
  }) {
    return ShopReward(
      id: id,
      title: title ?? this.title,
      costGold: costGold ?? this.costGold,
      iconId: iconId ?? this.iconId,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  factory ShopReward.fromFirestore(String id, Map<String, dynamic> map) {
    return ShopReward(
      id: id,
      title: (map['title'] as String?) ?? '',
      costGold: (map['cost_gold'] as num?)?.toInt() ?? 50,
      iconId: (map['icon_id'] as String?) ?? 'coin',
      description: (map['description'] as String?) ?? '',
      isActive: map['is_active'] != false,
      deletedAt: _parseDate(map['deleted_at']),
    );
  }

  Map<String, dynamic> toFirestoreMap() => <String, dynamic>{
    'title': title,
    'cost_gold': costGold,
    'icon_id': iconId,
    'description': description,
    'is_active': isActive,
  };
}

/// Append-only UUID redemption receipt mapped to `users/{uid}/reward_redemptions/{id}`.
@immutable
class RewardRedemption {
  const RewardRedemption({
    required this.id,
    required this.rewardId,
    required this.rewardTitle,
    required this.costGold,
    required this.redeemedAt,
  });

  final String id;
  final String rewardId;
  final String rewardTitle;
  final int costGold;
  final DateTime redeemedAt;

  factory RewardRedemption.fromFirestore(String id, Map<String, dynamic> map) {
    return RewardRedemption(
      id: id,
      rewardId: (map['reward_id'] as String?) ?? '',
      rewardTitle: (map['reward_title'] as String?) ?? '',
      costGold: (map['cost_gold'] as num?)?.toInt() ?? 0,
      redeemedAt: _parseDate(map['redeemed_at']) ?? DateTime.now(),
    );
  }
}

DateTime? _parseDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value);
  return null;
}

TaskType _parseTaskType(String? raw) {
  return switch (raw) {
    'daily' => TaskType.daily,
    'big' => TaskType.big,
    _ => TaskType.oneOff,
  };
}

GoalStatus _parseGoalStatus(String? raw) {
  return switch (raw) {
    'completed' => GoalStatus.completed,
    'archived' => GoalStatus.archived,
    _ => GoalStatus.active,
  };
}
