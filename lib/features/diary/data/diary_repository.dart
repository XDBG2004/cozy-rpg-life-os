import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/rpg_engine/rpg_engine.dart';
import '../../../core/services/demo_data_store.dart';
import '../../../core/services/firestore_safety.dart';
import '../domain/diary_models.dart';

/// Data layer contract for Daily Reflection Hub (Daily Status, Activities,
/// 3件好事, and 复盘) with conflict-proof UUID entries and daily WIS bonus cap.
abstract interface class DiaryRepository {
  Stream<DiaryDayRecord> watchDayRecord(String uid, String dateKey);
  Stream<List<DiaryEntry>> watchEntriesForDate(String uid, String dateKey);
  Stream<List<DiaryEntry>> watchAllEntries(String uid);

  Future<void> updateDayStatus(
    String uid, {
    required String dateKey,
    int? mood,
    int? energy,
    double? sleepHours,
  });

  /// Appends a conflict-proof UUID entry. Returns `(xp, gold)` if this entry
  /// unlocked the once-per-day WIS bonus for 3件好事 or 复盘.
  Future<(int, int)?> addEntry(
    String uid, {
    required String dateKey,
    required DiaryEntryType entryType,
    required String content,
    ReviewSection? reviewSection,
  });

  Future<void> softDeleteEntry(String uid, String entryId);
}

class FirestoreDiaryRepository implements DiaryRepository {
  FirestoreDiaryRepository({FirebaseFirestore? firestore, Uuid? uuid})
    : _firestoreOverride = firestore,
      _uuid = uuid ?? const Uuid();

  final FirebaseFirestore? _firestoreOverride;
  final Uuid _uuid;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Stream<DiaryDayRecord> watchDayRecord(String uid, String dateKey) {
    return _db.doc(FirestorePaths.diaryDay(uid, dateKey)).snapshots().map((doc) {
      final data = doc.data();
      if (data == null) return DiaryDayRecord(dateKey: dateKey);
      return DiaryDayRecord.fromFirestore(dateKey, data);
    });
  }

  @override
  Stream<List<DiaryEntry>> watchEntriesForDate(String uid, String dateKey) {
    return _db
        .collection(FirestorePaths.diaryEntries(uid))
        .where('date', isEqualTo: dateKey)
        .snapshots()
        .map((snap) {
          final entries = snap.docs
              .map((d) => DiaryEntry.fromFirestore(d.id, d.data()))
              .where((e) => !e.isDeleted)
              .toList()
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
          return entries;
        });
  }

  @override
  Stream<List<DiaryEntry>> watchAllEntries(String uid) {
    return _db
        .collection(FirestorePaths.diaryEntries(uid))
        .orderBy('created_at', descending: true)
        .limit(250)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => DiaryEntry.fromFirestore(d.id, d.data()))
              .where((e) => !e.isDeleted)
              .toList(growable: false),
        );
  }

  @override
  Future<void> updateDayStatus(
    String uid, {
    required String dateKey,
    int? mood,
    int? energy,
    double? sleepHours,
  }) async {
    final patch = <String, dynamic>{
      if (mood != null) 'mood': mood.clamp(1, 5),
      if (energy != null) 'energy': energy.clamp(1, 5),
      'sleep_hours': ?sleepHours,
      'updated_at': FieldValue.serverTimestamp(),
    };
    await _db
        .doc(FirestorePaths.diaryDay(uid, dateKey))
        .set(FirestoreSafety.sanitizeMap(patch), SetOptions(merge: true));
  }

  @override
  Future<(int, int)?> addEntry(
    String uid, {
    required String dateKey,
    required DiaryEntryType entryType,
    required String content,
    ReviewSection? reviewSection,
  }) async {
    final entryId = _uuid.v4();
    final entry = DiaryEntry(
      id: entryId,
      date: dateKey,
      entryType: entryType,
      content: content.trim(),
      reviewSection: reviewSection,
      createdAt: DateTime.now(),
      deviceTag: currentDeviceTag(),
    );

    await _db.collection(FirestorePaths.diaryEntries(uid)).doc(entryId).set(
      FirestoreSafety.sanitizeMap({
        ...entry.toFirestoreMap(),
        'created_at': FieldValue.serverTimestamp(),
      }),
    );

    // Check once-per-day WIS XP + Gold bonus caps (AGENTS.md Section 7)
    final dayRef = _db.doc(FirestorePaths.diaryDay(uid, dateKey));
    final daySnap = await dayRef.get();
    final dayData = daySnap.data() ?? <String, dynamic>{};

    if (entryType == DiaryEntryType.goodThing &&
        dayData['good_things_bonus_claimed'] != true) {
      final existingGood = await _db
          .collection(FirestorePaths.diaryEntries(uid))
          .where('date', isEqualTo: dateKey)
          .where('entry_type', isEqualTo: 'good_thing')
          .get();
      final activeCount = existingGood.docs
          .where((d) => d.data()['deleted_at'] == null)
          .length;
      if (activeCount >= 3) {
        final batch = _db.batch();
        batch.set(
          dayRef,
          FirestoreSafety.sanitizeMap({
            'good_things_bonus_claimed': true,
            'updated_at': FieldValue.serverTimestamp(),
          }),
          SetOptions(merge: true),
        );
        batch.set(
          _db.doc(FirestorePaths.profileMain(uid)),
          FirestoreSafety.atomicIncrements({
            'total_xp': RpgEngine.goodThingsDailyWisXp,
            'gold': RpgEngine.goodThingsDailyGold,
          }),
          SetOptions(merge: true),
        );
        batch.set(
          _db.doc(FirestorePaths.stat(uid, 'WIS')),
          FirestoreSafety.atomicIncrements({
            'xp': RpgEngine.goodThingsDailyWisXp,
          }),
          SetOptions(merge: true),
        );
        await batch.commit();
        return (RpgEngine.goodThingsDailyWisXp, RpgEngine.goodThingsDailyGold);
      }
    }

    if (entryType == DiaryEntryType.review &&
        dayData['review_bonus_claimed'] != true) {
      final batch = _db.batch();
      batch.set(
        dayRef,
        FirestoreSafety.sanitizeMap({
          'review_bonus_claimed': true,
          'updated_at': FieldValue.serverTimestamp(),
        }),
        SetOptions(merge: true),
      );
      batch.set(
        _db.doc(FirestorePaths.profileMain(uid)),
        FirestoreSafety.atomicIncrements({
          'total_xp': RpgEngine.dailyReviewWisXp,
          'gold': RpgEngine.dailyReviewGold,
        }),
        SetOptions(merge: true),
      );
      batch.set(
        _db.doc(FirestorePaths.stat(uid, 'WIS')),
        FirestoreSafety.atomicIncrements({'xp': RpgEngine.dailyReviewWisXp}),
        SetOptions(merge: true),
      );
      await batch.commit();
      return (RpgEngine.dailyReviewWisXp, RpgEngine.dailyReviewGold);
    }

    return null;
  }

  @override
  Future<void> softDeleteEntry(String uid, String entryId) async {
    await _db
        .collection(FirestorePaths.diaryEntries(uid))
        .doc(entryId)
        .set(FirestoreSafety.softDeletePatch(), SetOptions(merge: true));
  }
}

class DemoDiaryRepository implements DiaryRepository {
  DemoDiaryRepository(this._store);

  final DemoDataStore _store;

  @override
  Stream<DiaryDayRecord> watchDayRecord(String uid, String dateKey) =>
      _store.watchDiaryDay(dateKey);

  @override
  Stream<List<DiaryEntry>> watchEntriesForDate(String uid, String dateKey) =>
      _store.watchAllDiaryEntries().map(
        (all) => all.where((e) => e.date == dateKey).toList(growable: false),
      );

  @override
  Stream<List<DiaryEntry>> watchAllEntries(String uid) =>
      _store.watchAllDiaryEntries();

  @override
  Future<void> updateDayStatus(
    String uid, {
    required String dateKey,
    int? mood,
    int? energy,
    double? sleepHours,
  }) async {
    _store.logTodayMood(
      dateKey: dateKey,
      mood: mood,
      energy: energy,
      sleepHours: sleepHours,
      awardBonusXp: false,
    );
  }

  @override
  Future<(int, int)?> addEntry(
    String uid, {
    required String dateKey,
    required DiaryEntryType entryType,
    required String content,
    ReviewSection? reviewSection,
  }) async {
    return _store.addDiaryEntry(
      dateKey: dateKey,
      entryType: entryType,
      content: content,
      reviewSection: reviewSection,
    );
  }

  @override
  Future<void> softDeleteEntry(String uid, String entryId) async {
    _store.softDeleteDiaryEntry(entryId);
  }
}
