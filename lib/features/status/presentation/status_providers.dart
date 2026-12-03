import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/demo_data_store.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../data/status_repository.dart';
import '../domain/status_models.dart';

/// Today's local date key (`YYYY-MM-DD`) used for `diary_days/{YYYY-MM-DD}`.
String todayDateKey([DateTime? now]) =>
    DateFormat('yyyy-MM-dd').format(now ?? DateTime.now());

/// Selects [FirestoreStatusRepository] for live Firebase users and
/// [DemoStatusRepository] for Local Demo Mode.
final statusRepositoryProvider = Provider<StatusRepository>((ref) {
  final bootstrap = ref.watch(firebaseBootstrapProvider);
  final user = ref.watch(currentUserProvider);

  if (!bootstrap.isConfigured || user == null || user.isDemo) {
    final store = ref.watch(demoDataStoreProvider);
    return DemoStatusRepository(store);
  }
  return FirestoreStatusRepository();
});

final profileStreamProvider = StreamProvider<AdventurerProfile>((ref) {
  final user = ref.watch(currentUserProvider);
  final repo = ref.watch(statusRepositoryProvider);
  final uid = user?.uid ?? AppUser.demoAdventurer.uid;
  final fallbackName = user?.displayName ?? AppUser.demoAdventurer.displayName;

  // Ensure initial profile & default stats exist (idempotent merge).
  repo.ensureSeeded(uid, fallbackDisplayName: fallbackName);

  return repo.watchProfile(uid, fallbackDisplayName: fallbackName);
});

final statsStreamProvider = StreamProvider<List<RpgStat>>((ref) {
  final user = ref.watch(currentUserProvider);
  final repo = ref.watch(statusRepositoryProvider);
  final uid = user?.uid ?? AppUser.demoAdventurer.uid;
  return repo.watchStats(uid);
});

final todayMoodStreamProvider = StreamProvider<DailyMoodSnapshot?>((ref) {
  final user = ref.watch(currentUserProvider);
  final repo = ref.watch(statusRepositoryProvider);
  final uid = user?.uid ?? AppUser.demoAdventurer.uid;
  return repo.watchTodayMood(uid, todayDateKey());
});

final latestWeightStreamProvider = StreamProvider<WeightSnapshot?>((ref) {
  final user = ref.watch(currentUserProvider);
  final repo = ref.watch(statusRepositoryProvider);
  final uid = user?.uid ?? AppUser.demoAdventurer.uid;
  return repo.watchLatestWeight(uid);
});

/// Combined live dashboard snapshot for the Status screen.
final statusDashboardProvider = Provider<AsyncValue<StatusDashboardData>>((ref) {
  final profileAsync = ref.watch(profileStreamProvider);
  final statsAsync = ref.watch(statsStreamProvider);
  final moodAsync = ref.watch(todayMoodStreamProvider);
  final weightAsync = ref.watch(latestWeightStreamProvider);

  if (profileAsync.hasError) {
    return AsyncValue.error(profileAsync.error!, profileAsync.stackTrace!);
  }
  if (statsAsync.hasError) {
    return AsyncValue.error(statsAsync.error!, statsAsync.stackTrace!);
  }

  final profile = profileAsync.value;
  final stats = statsAsync.value;
  if (profile == null || stats == null) {
    return const AsyncValue.loading();
  }

  return AsyncValue.data(
    StatusDashboardData(
      profile: profile,
      stats: stats,
      todayMood: moodAsync.value,
      latestWeight: weightAsync.value,
    ),
  );
});

/// Presentation-friendly command facade delegating mutations to [StatusRepository].
class StatusActions {
  StatusActions(this._ref);

  final Ref _ref;

  String get _uid =>
      _ref.read(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;

  StatusRepository get _repo => _ref.read(statusRepositoryProvider);

  Future<void> updateProfile({
    String? displayName,
    DateTime? birthdate,
    String? avatarId,
    double? heightCm,
    double? targetWeightKg,
  }) {
    return _repo.updateProfileFields(
      _uid,
      displayName: displayName,
      birthdate: birthdate,
      avatarId: avatarId,
      heightCm: heightCm,
      targetWeightKg: targetWeightKg,
    );
  }

  Future<void> upsertStat({
    required String statKey,
    required String label,
    String? description,
  }) {
    return _repo.upsertStat(
      _uid,
      statKey: statKey,
      label: label,
      description: description,
    );
  }

  Future<void> logTodayMood({
    int? mood,
    int? energy,
    double? sleepHours,
  }) {
    return _repo.logTodayMood(
      _uid,
      dateKey: todayDateKey(),
      mood: mood,
      energy: energy,
      sleepHours: sleepHours,
    );
  }

  Future<void> logWeight({
    required double weightKg,
    double? bodyFatPct,
  }) {
    return _repo.logWeight(
      _uid,
      weightKg: weightKg,
      bodyFatPct: bodyFatPct,
    );
  }
}

final statusActionsProvider = Provider<StatusActions>((ref) {
  return StatusActions(ref);
});
