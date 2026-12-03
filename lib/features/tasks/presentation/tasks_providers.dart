import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/demo_data_store.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../status/presentation/status_providers.dart';
import '../data/tasks_repository.dart';
import '../domain/task_models.dart';

final tasksRepositoryProvider = Provider<TasksRepository>((ref) {
  final bootstrap = ref.watch(firebaseBootstrapProvider);
  final user = ref.watch(currentUserProvider);
  if (!bootstrap.isConfigured || user == null || user.isDemo) {
    return DemoTasksRepository(ref.watch(demoDataStoreProvider));
  }
  return FirestoreTasksRepository();
});

final goalsStreamProvider = StreamProvider<List<LifeGoal>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;
  return ref.watch(tasksRepositoryProvider).watchGoals(uid);
});

final tasksStreamProvider = StreamProvider<List<RpgTask>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;
  return ref.watch(tasksRepositoryProvider).watchTasks(uid);
});

final taskLogsStreamProvider = StreamProvider<List<TaskCompletionLog>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;
  return ref.watch(tasksRepositoryProvider).watchTaskLogs(uid);
});

final rewardsStreamProvider = StreamProvider<List<ShopReward>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;
  return ref.watch(tasksRepositoryProvider).watchRewards(uid);
});

final redemptionsStreamProvider = StreamProvider<List<RewardRedemption>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;
  return ref.watch(tasksRepositoryProvider).watchRedemptions(uid);
});

class TasksActions {
  TasksActions(this._ref);

  final Ref _ref;

  String get _uid =>
      _ref.read(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;

  TasksRepository get _repo => _ref.read(tasksRepositoryProvider);

  Future<void> saveGoal({
    String? id,
    required String title,
    required String description,
    DateTime? targetDate,
    GoalStatus status = GoalStatus.active,
    String colorHex = '#266F45',
  }) => _repo.saveGoal(
    _uid,
    id: id,
    title: title,
    description: description,
    targetDate: targetDate,
    status: status,
    colorHex: colorHex,
  );

  Future<void> deleteGoal(String goalId) => _repo.deleteGoal(_uid, goalId);

  Future<void> createTask({
    required String title,
    required TaskType taskType,
    required int difficulty,
    required String statKey,
    String? goalId,
    String? parentTaskId,
    DateTime? dueDate,
  }) => _repo.createTask(
    _uid,
    title: title,
    taskType: taskType,
    difficulty: difficulty,
    statKey: statKey,
    goalId: goalId,
    parentTaskId: parentTaskId,
    dueDate: dueDate,
  );

  Future<void> deleteTask(String taskId) => _repo.deleteTask(_uid, taskId);

  Future<TaskCompletionLog?> completeTask(RpgTask task) =>
      _repo.completeTask(_uid, task);

  Future<void> saveReward({
    String? id,
    required String title,
    required int costGold,
    String iconId = 'coin',
    String description = '',
  }) => _repo.saveReward(
    _uid,
    id: id,
    title: title,
    costGold: costGold,
    iconId: iconId,
    description: description,
  );

  Future<void> deleteReward(String rewardId) =>
      _repo.deleteReward(_uid, rewardId);

  Future<RewardRedemption?> redeemReward(ShopReward reward) {
    final currentGold = _ref.read(profileStreamProvider).value?.gold ?? 0;
    return _repo.redeemReward(
      _uid,
      reward: reward,
      currentGold: currentGold,
    );
  }
}

final tasksActionsProvider = Provider<TasksActions>((ref) => TasksActions(ref));
