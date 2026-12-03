import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/demo_data_store.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../tasks/domain/task_models.dart';
import '../../tasks/presentation/tasks_providers.dart';
import '../data/diary_repository.dart';
import '../domain/diary_models.dart';

/// Selected date for the Diary Daily Reflection Hub.
class SelectedDiaryDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void selectDate(DateTime date) {
    state = DateTime(date.year, date.month, date.day);
  }

  void previousDay() {
    state = state.subtract(const Duration(days: 1));
  }

  void nextDay() {
    state = state.add(const Duration(days: 1));
  }

  void goToday() {
    final now = DateTime.now();
    state = DateTime(now.year, now.month, now.day);
  }
}

final selectedDiaryDateProvider =
    NotifierProvider<SelectedDiaryDateNotifier, DateTime>(
      SelectedDiaryDateNotifier.new,
    );

final selectedDiaryDateKeyProvider = Provider<String>((ref) {
  final date = ref.watch(selectedDiaryDateProvider);
  return DateFormat('yyyy-MM-dd').format(date);
});

final diaryRepositoryProvider = Provider<DiaryRepository>((ref) {
  final bootstrap = ref.watch(firebaseBootstrapProvider);
  final user = ref.watch(currentUserProvider);
  if (!bootstrap.isConfigured || user == null || user.isDemo) {
    return DemoDiaryRepository(ref.watch(demoDataStoreProvider));
  }
  return FirestoreDiaryRepository();
});

final diaryDayRecordProvider = StreamProvider<DiaryDayRecord>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;
  final dateKey = ref.watch(selectedDiaryDateKeyProvider);
  return ref.watch(diaryRepositoryProvider).watchDayRecord(uid, dateKey);
});

final diaryEntriesForSelectedDateProvider = StreamProvider<List<DiaryEntry>>((
  ref,
) {
  final uid = ref.watch(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;
  final dateKey = ref.watch(selectedDiaryDateKeyProvider);
  return ref.watch(diaryRepositoryProvider).watchEntriesForDate(uid, dateKey);
});

final allDiaryEntriesStreamProvider = StreamProvider<List<DiaryEntry>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;
  return ref.watch(diaryRepositoryProvider).watchAllEntries(uid);
});

/// Cross-module auto-pulled Completed Tasks for the currently selected Diary date!
final completedTasksForSelectedDiaryDateProvider =
    Provider<List<TaskCompletionLog>>((ref) {
      final dateKey = ref.watch(selectedDiaryDateKeyProvider);
      final logs = ref.watch(taskLogsStreamProvider).value ?? const [];
      return logs
          .where((log) => log.completedDate == dateKey)
          .toList(growable: false);
    });

class DiaryActions {
  DiaryActions(this._ref);

  final Ref _ref;

  String get _uid =>
      _ref.read(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;

  String get _dateKey => _ref.read(selectedDiaryDateKeyProvider);

  DiaryRepository get _repo => _ref.read(diaryRepositoryProvider);

  Future<void> updateStatus({int? mood, int? energy, double? sleepHours}) =>
      _repo.updateDayStatus(
        _uid,
        dateKey: _dateKey,
        mood: mood,
        energy: energy,
        sleepHours: sleepHours,
      );

  Future<(int, int)?> addEntry({
    required DiaryEntryType entryType,
    required String content,
    ReviewSection? reviewSection,
  }) => _repo.addEntry(
    _uid,
    dateKey: _dateKey,
    entryType: entryType,
    content: content,
    reviewSection: reviewSection,
  );

  Future<void> deleteEntry(String entryId) =>
      _repo.softDeleteEntry(_uid, entryId);
}

final diaryActionsProvider = Provider<DiaryActions>((ref) => DiaryActions(ref));
