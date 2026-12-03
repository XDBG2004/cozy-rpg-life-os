import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/rpg_engine/rpg_engine.dart';
import '../../../core/services/demo_data_store.dart';
import '../../../core/services/firestore_safety.dart';
import '../domain/status_models.dart';

/// Data abstraction for the Status screen & RPG progression engine.
///
/// Presentation widgets never touch Firestore directly — they interact through
/// this interface (strict Data -> Domain -> Presentation separation).
abstract interface class StatusRepository {
  Stream<AdventurerProfile> watchProfile(
    String uid, {
    required String fallbackDisplayName,
  });

  Stream<List<RpgStat>> watchStats(String uid);

  Stream<DailyMoodSnapshot?> watchTodayMood(String uid, String dateKey);

  Stream<WeightSnapshot?> watchLatestWeight(String uid);

  Future<void> ensureSeeded(
    String uid, {
    required String fallbackDisplayName,
  });

  Future<void> updateProfileFields(
    String uid, {
    String? displayName,
    DateTime? birthdate,
    String? avatarId,
    double? heightCm,
    double? targetWeightKg,
  });

  /// Atomically increments `total_xp`, `gold`, and optional `stats/{statKey}.xp`
  /// using `FieldValue.increment(delta)` and writes an append-only XP event log.
  Future<void> awardProgress(
    String uid, {
    int xpDelta = 0,
    int goldDelta = 0,
    String? statKey,
    int statXpDelta = 0,
    required String reason,
  });

  /// Renames an existing stat or creates a custom user-defined stat (e.g. `CHA`).
  Future<void> upsertStat(
    String uid, {
    required String statKey,
    required String label,
    String? description,
  });

  /// Field-level merge update on `diary_days/{YYYY-MM-DD}`.
  Future<void> logTodayMood(
    String uid, {
    required String dateKey,
    int? mood,
    int? energy,
    double? sleepHours,
    bool awardBonusXp = true,
  });

  /// Appends a UUID `weight_logs/{id}` document and atomically awards VIT XP.
  Future<void> logWeight(
    String uid, {
    required double weightKg,
    double? bodyFatPct,
  });
}

/// Cloud Firestore implementation strictly following AGENTS.md Sections 5 & 6:
/// - `FieldValue.increment(delta)` for all XP/Gold/stat XP totals
/// - Append-only UUID documents for `weight_logs` and `xp_events`
/// - Field-level `SetOptions(merge: true)` on `profile/main` and `diary_days`
/// - Windows-safe map key sanitization via [FirestoreSafety.sanitizeMap]
class FirestoreStatusRepository implements StatusRepository {
  FirestoreStatusRepository({FirebaseFirestore? firestore, Uuid? uuid})
    : _firestoreOverride = firestore,
      _uuid = uuid ?? const Uuid();

  final FirebaseFirestore? _firestoreOverride;
  final Uuid _uuid;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Stream<AdventurerProfile> watchProfile(
    String uid, {
    required String fallbackDisplayName,
  }) {
    return _db.doc(FirestorePaths.profileMain(uid)).snapshots().map((doc) {
      final data = doc.data();
      if (data == null) {
        return AdventurerProfile(
          displayName: fallbackDisplayName,
          birthdate: DateTime(1999, 6, 15),
          avatarId: 'knight',
          totalXp: 0,
          gold: 0,
          currentStreak: 0,
        );
      }
      return AdventurerProfile.fromFirestore(
        data,
        fallbackName: fallbackDisplayName,
      );
    });
  }

  @override
  Stream<List<RpgStat>> watchStats(String uid) {
    return _db.collection(FirestorePaths.stats(uid)).snapshots().map((snap) {
      if (snap.docs.isEmpty) {
        return RpgStat.defaults;
      }
      final byKey = <String, RpgStat>{
        for (final def in RpgStat.defaults) def.key: def,
      };
      for (final doc in snap.docs) {
        final data = doc.data();
        if (data['deleted_at'] != null) continue;
        final stat = RpgStat.fromFirestore(doc.id, data);
        byKey[stat.key] = stat;
      }
      final list = byKey.values.toList()
        ..sort((a, b) {
          final cmp = a.sortOrder.compareTo(b.sortOrder);
          return cmp != 0 ? cmp : a.key.compareTo(b.key);
        });
      return list;
    });
  }

  @override
  Stream<DailyMoodSnapshot?> watchTodayMood(String uid, String dateKey) {
    return _db.doc(FirestorePaths.diaryDay(uid, dateKey)).snapshots().map((doc) {
      final data = doc.data();
      if (data == null) return null;
      return DailyMoodSnapshot.fromFirestore(dateKey, data);
    });
  }

  @override
  Stream<WeightSnapshot?> watchLatestWeight(String uid) {
    return _db
        .collection(FirestorePaths.weightLogs(uid))
        .orderBy('logged_at', descending: true)
        .limit(5)
        .snapshots()
        .map((snap) {
          for (final doc in snap.docs) {
            final data = doc.data();
            if (data['deleted_at'] != null) continue;
            return WeightSnapshot.fromFirestore(doc.id, data);
          }
          return null;
        });
  }

  @override
  Future<void> ensureSeeded(
    String uid, {
    required String fallbackDisplayName,
  }) async {
    final profileRef = _db.doc(FirestorePaths.profileMain(uid));
    final profileSnap = await profileRef.get();
    final batch = _db.batch();
    var hasWrites = false;

    if (!profileSnap.exists) {
      final initial = AdventurerProfile(
        displayName: fallbackDisplayName,
        birthdate: DateTime(1999, 6, 15),
        avatarId: 'knight',
        totalXp: 0,
        gold: 0,
        currentStreak: 0,
      );
      batch.set(
        profileRef,
        FirestoreSafety.sanitizeMap({
          ...initial.toInitialFirestoreMap(),
          'updated_at': FieldValue.serverTimestamp(),
        }),
        SetOptions(merge: true),
      );
      hasWrites = true;
    }

    final statsSnap = await _db.collection(FirestorePaths.stats(uid)).get();
    final existingKeys = statsSnap.docs.map((d) => d.id.toUpperCase()).toSet();
    for (final stat in RpgStat.defaults) {
      if (!existingKeys.contains(stat.key)) {
        batch.set(
          _db.doc(FirestorePaths.stat(uid, stat.key)),
          FirestoreSafety.sanitizeMap({
            ...stat.toInitialFirestoreMap(),
            'updated_at': FieldValue.serverTimestamp(),
          }),
          SetOptions(merge: true),
        );
        hasWrites = true;
      }
    }

    if (hasWrites) {
      await batch.commit();
    }
  }

  @override
  Future<void> updateProfileFields(
    String uid, {
    String? displayName,
    DateTime? birthdate,
    String? avatarId,
    double? heightCm,
    double? targetWeightKg,
  }) async {
    final patch = <String, dynamic>{
      if (displayName != null && displayName.trim().isNotEmpty)
        'display_name': displayName.trim(),
      if (birthdate != null) 'birthdate': birthdate.toIso8601String(),
      if (avatarId != null && avatarId.trim().isNotEmpty)
        'avatar_id': avatarId.trim(),
      'height_cm': ?heightCm,
      'target_weight_kg': ?targetWeightKg,
      'updated_at': FieldValue.serverTimestamp(),
    };
    if (patch.length <= 1) return;
    await _db
        .doc(FirestorePaths.profileMain(uid))
        .set(FirestoreSafety.sanitizeMap(patch), SetOptions(merge: true));
  }

  @override
  Future<void> awardProgress(
    String uid, {
    int xpDelta = 0,
    int goldDelta = 0,
    String? statKey,
    int statXpDelta = 0,
    required String reason,
  }) async {
    final batch = _db.batch();

    final profileDeltas = <String, num>{
      if (xpDelta != 0) 'total_xp': xpDelta,
      if (goldDelta != 0) 'gold': goldDelta,
    };
    if (profileDeltas.isNotEmpty) {
      batch.set(
        _db.doc(FirestorePaths.profileMain(uid)),
        FirestoreSafety.atomicIncrements(profileDeltas),
        SetOptions(merge: true),
      );
    }

    if (statKey != null && statXpDelta != 0) {
      final upper = statKey.trim().toUpperCase();
      if (!FirestoreSafety.isUnsafeKey(upper)) {
        batch.set(
          _db.doc(FirestorePaths.stat(uid, upper)),
          FirestoreSafety.atomicIncrements({'xp': statXpDelta}),
          SetOptions(merge: true),
        );
      }
    }

    // Append-only UUID XP event document (conflict-safe across offline devices)
    final eventId = _uuid.v4();
    batch.set(
      _db.collection('${FirestorePaths.userRoot(uid)}/xp_events').doc(eventId),
      FirestoreSafety.sanitizeMap({
        'xp_delta': xpDelta,
        'gold_delta': goldDelta,
        if (statKey != null) 'stat_key': statKey.trim().toUpperCase(),
        'stat_xp_delta': statXpDelta,
        'reason': reason,
        'created_at': FieldValue.serverTimestamp(),
      }),
    );

    await batch.commit();
  }

  @override
  Future<void> upsertStat(
    String uid, {
    required String statKey,
    required String label,
    String? description,
  }) async {
    final upper = statKey.trim().toUpperCase();
    if (FirestoreSafety.isUnsafeKey(upper)) return;
    final ref = _db.doc(FirestorePaths.stat(uid, upper));
    final existing = await ref.get();

    final patch = <String, dynamic>{
      'label': label.trim(),
      if (description != null) 'description': description.trim(),
      if (!existing.exists) 'xp': 0,
      if (!existing.exists) 'level': 1,
      if (!existing.exists) 'sort_order': 50,
      'updated_at': FieldValue.serverTimestamp(),
    };
    await ref.set(FirestoreSafety.sanitizeMap(patch), SetOptions(merge: true));
  }

  @override
  Future<void> logTodayMood(
    String uid, {
    required String dateKey,
    int? mood,
    int? energy,
    double? sleepHours,
    bool awardBonusXp = true,
  }) async {
    final docRef = _db.doc(FirestorePaths.diaryDay(uid, dateKey));
    final existing = await docRef.get();
    final alreadyAwarded = existing.data()?['mood_xp_awarded'] == true;

    final patch = <String, dynamic>{
      if (mood != null) 'mood': mood.clamp(1, 5),
      if (energy != null) 'energy': energy.clamp(1, 5),
      'sleep_hours': ?sleepHours,
      if (awardBonusXp && !alreadyAwarded) 'mood_xp_awarded': true,
      'updated_at': FieldValue.serverTimestamp(),
    };

    await docRef.set(
      FirestoreSafety.sanitizeMap(patch),
      SetOptions(merge: true),
    );

    if (awardBonusXp && !alreadyAwarded) {
      await awardProgress(
        uid,
        xpDelta: RpgEngine.moodCheckInVitXp,
        goldDelta: RpgEngine.moodCheckInGold,
        statKey: 'VIT',
        statXpDelta: RpgEngine.moodCheckInVitXp,
        reason: 'daily_mood_checkin_$dateKey',
      );
    }
  }

  @override
  Future<void> logWeight(
    String uid, {
    required double weightKg,
    double? bodyFatPct,
  }) async {
    final id = _uuid.v4();
    await _db
        .collection(FirestorePaths.weightLogs(uid))
        .doc(id)
        .set(
          FirestoreSafety.sanitizeMap({
            'weight_kg': weightKg,
            'body_fat_pct': ?bodyFatPct,
            'logged_at': FieldValue.serverTimestamp(),
          }),
        );

    await awardProgress(
      uid,
      xpDelta: RpgEngine.weightLogVitXp,
      goldDelta: RpgEngine.weightLogGold,
      statKey: 'VIT',
      statXpDelta: RpgEngine.weightLogVitXp,
      reason: 'weight_log_$id',
    );
  }
}

/// Demo Mode implementation backed by the reactive [DemoDataStore].
class DemoStatusRepository implements StatusRepository {
  DemoStatusRepository(this._store);

  final DemoDataStore _store;

  @override
  Stream<AdventurerProfile> watchProfile(
    String uid, {
    required String fallbackDisplayName,
  }) => _store.watchProfile();

  @override
  Stream<List<RpgStat>> watchStats(String uid) => _store.watchStats();

  @override
  Stream<DailyMoodSnapshot?> watchTodayMood(String uid, String dateKey) =>
      _store.watchMood(dateKey);

  @override
  Stream<WeightSnapshot?> watchLatestWeight(String uid) =>
      _store.watchLatestWeight();

  @override
  Future<void> ensureSeeded(
    String uid, {
    required String fallbackDisplayName,
  }) async {
    _store.ensureDisplayName(fallbackDisplayName);
  }

  @override
  Future<void> updateProfileFields(
    String uid, {
    String? displayName,
    DateTime? birthdate,
    String? avatarId,
    double? heightCm,
    double? targetWeightKg,
  }) async {
    _store.updateProfile(
      displayName: displayName,
      birthdate: birthdate,
      avatarId: avatarId,
      heightCm: heightCm,
      targetWeightKg: targetWeightKg,
    );
  }

  @override
  Future<void> awardProgress(
    String uid, {
    int xpDelta = 0,
    int goldDelta = 0,
    String? statKey,
    int statXpDelta = 0,
    required String reason,
  }) async {
    _store.awardProgress(
      xpDelta: xpDelta,
      goldDelta: goldDelta,
      statKey: statKey,
      statXpDelta: statXpDelta,
    );
  }

  @override
  Future<void> upsertStat(
    String uid, {
    required String statKey,
    required String label,
    String? description,
  }) async {
    _store.upsertStat(
      statKey: statKey,
      label: label,
      description: description,
    );
  }

  @override
  Future<void> logTodayMood(
    String uid, {
    required String dateKey,
    int? mood,
    int? energy,
    double? sleepHours,
    bool awardBonusXp = true,
  }) async {
    _store.logTodayMood(
      dateKey: dateKey,
      mood: mood,
      energy: energy,
      sleepHours: sleepHours,
      awardBonusXp: awardBonusXp,
    );
  }

  @override
  Future<void> logWeight(
    String uid, {
    required double weightKg,
    double? bodyFatPct,
  }) async {
    _store.logWeight(weightKg: weightKg, bodyFatPct: bodyFatPct);
  }
}
