import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/rpg_engine/rpg_engine.dart';
import '../../../core/services/demo_data_store.dart';
import '../../../core/services/firestore_safety.dart';
import '../../../core/services/notification_service.dart';
import '../../status/domain/status_models.dart';
import '../domain/health_models.dart';

/// Data layer contract for Vaccines (auto-syncing Calendar boosters + reminders),
/// Health Records, and Weight Logs.
abstract interface class HealthRepository {
  Stream<List<VaccineRecord>> watchVaccines(String uid);
  Stream<List<HealthRecord>> watchHealthRecords(String uid);
  Stream<List<WeightSnapshot>> watchWeightLogs(String uid);

  Future<void> saveVaccine(
    String uid, {
    String? id,
    required String vaccineName,
    required int doseNumber,
    required DateTime dateTaken,
    DateTime? nextDueDate,
    String clinicNotes = '',
    String? driveFileId,
  });

  Future<void> deleteVaccine(String uid, String id);

  Future<void> saveHealthRecord(
    String uid, {
    String? id,
    required String title,
    required String category,
    required DateTime recordDate,
    String notes = '',
    String? driveFileId,
  });

  Future<void> deleteHealthRecord(String uid, String id);

  Future<void> logWeight(
    String uid, {
    required double weightKg,
    double? bodyFatPct,
  });
}

class FirestoreHealthRepository implements HealthRepository {
  FirestoreHealthRepository({
    required this.notifications,
    FirebaseFirestore? firestore,
    Uuid? uuid,
  }) : _firestoreOverride = firestore,
       _uuid = uuid ?? const Uuid();

  final NotificationService notifications;
  final FirebaseFirestore? _firestoreOverride;
  final Uuid _uuid;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Stream<List<VaccineRecord>> watchVaccines(String uid) {
    return _db
        .collection(FirestorePaths.vaccineRecords(uid))
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => VaccineRecord.fromFirestore(d.id, d.data()))
              .where((v) => !v.isDeleted)
              .toList()
            ..sort((a, b) => b.dateTaken.compareTo(a.dateTaken));
          return list;
        });
  }

  @override
  Stream<List<HealthRecord>> watchHealthRecords(String uid) {
    return _db
        .collection(FirestorePaths.healthRecords(uid))
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => HealthRecord.fromFirestore(d.id, d.data()))
              .where((h) => !h.isDeleted)
              .toList()
            ..sort((a, b) => b.recordDate.compareTo(a.recordDate));
          return list;
        });
  }

  @override
  Stream<List<WeightSnapshot>> watchWeightLogs(String uid) {
    return _db
        .collection(FirestorePaths.weightLogs(uid))
        .orderBy('logged_at', descending: true)
        .limit(120)
        .snapshots()
        .map((snap) {
          return snap.docs
              .where((d) => d.data()['deleted_at'] == null)
              .map((d) => WeightSnapshot.fromFirestore(d.id, d.data()))
              .toList(growable: false);
        });
  }

  @override
  Future<void> saveVaccine(
    String uid, {
    String? id,
    required String vaccineName,
    required int doseNumber,
    required DateTime dateTaken,
    DateTime? nextDueDate,
    String clinicNotes = '',
    String? driveFileId,
  }) async {
    final recordId = id ?? _uuid.v4();
    final batch = _db.batch();
    final record = VaccineRecord(
      id: recordId,
      vaccineName: vaccineName.trim(),
      doseNumber: doseNumber,
      dateTaken: dateTaken,
      nextDueDate: nextDueDate,
      clinicNotes: clinicNotes.trim(),
      driveFileId: driveFileId,
    );

    batch.set(
      _db.collection(FirestorePaths.vaccineRecords(uid)).doc(recordId),
      FirestoreSafety.sanitizeMap({
        ...record.toFirestoreMap(),
        'updated_at': FieldValue.serverTimestamp(),
      }),
      SetOptions(merge: true),
    );

    // Cross-module automation (AGENTS.md Section 7):
    // Auto-create/update linked calendar_events doc + schedule local notification
    final calId = 'vaccine_$recordId';
    final calRef = _db.collection(FirestorePaths.calendarEvents(uid)).doc(calId);
    if (nextDueDate != null) {
      final startAt = DateTime(
        nextDueDate.year,
        nextDueDate.month,
        nextDueDate.day,
        9,
        0,
      );
      batch.set(
        calRef,
        FirestoreSafety.sanitizeMap({
          'title':
              '${record.vaccineName} (Dose ${record.doseNumber + 1} Booster)',
          'start_at': startAt.toIso8601String(),
          'event_type': 'vaccine',
          'is_recurring_yearly': false,
          'notify_before_mins': 1440,
          'source_id': recordId,
          'color_hex': '#266F45',
          'deleted_at': null,
          'updated_at': FieldValue.serverTimestamp(),
        }),
        SetOptions(merge: true),
      );
      await batch.commit();
      await notifications.scheduleReminder(
        eventKey: calId,
        title: 'Vaccine Booster Due: ${record.vaccineName}',
        body: 'Dose ${record.doseNumber + 1} booster reminder.',
        scheduledAt: startAt,
        notifyBeforeMins: 1440,
      );
    } else {
      batch.set(
        calRef,
        FirestoreSafety.softDeletePatch(),
        SetOptions(merge: true),
      );
      await batch.commit();
      await notifications.cancelReminder(calId);
    }
  }

  @override
  Future<void> deleteVaccine(String uid, String id) async {
    final calId = 'vaccine_$id';
    final batch = _db.batch();
    batch.set(
      _db.collection(FirestorePaths.vaccineRecords(uid)).doc(id),
      FirestoreSafety.softDeletePatch(),
      SetOptions(merge: true),
    );
    batch.set(
      _db.collection(FirestorePaths.calendarEvents(uid)).doc(calId),
      FirestoreSafety.softDeletePatch(),
      SetOptions(merge: true),
    );
    await batch.commit();
    await notifications.cancelReminder(calId);
  }

  @override
  Future<void> saveHealthRecord(
    String uid, {
    String? id,
    required String title,
    required String category,
    required DateTime recordDate,
    String notes = '',
    String? driveFileId,
  }) async {
    final recordId = id ?? _uuid.v4();
    final record = HealthRecord(
      id: recordId,
      title: title.trim(),
      category: category,
      recordDate: recordDate,
      notes: notes.trim(),
      driveFileId: driveFileId,
    );
    await _db.collection(FirestorePaths.healthRecords(uid)).doc(recordId).set(
      FirestoreSafety.sanitizeMap({
        ...record.toFirestoreMap(),
        'updated_at': FieldValue.serverTimestamp(),
      }),
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> deleteHealthRecord(String uid, String id) async {
    await _db
        .collection(FirestorePaths.healthRecords(uid))
        .doc(id)
        .set(FirestoreSafety.softDeletePatch(), SetOptions(merge: true));
  }

  @override
  Future<void> logWeight(
    String uid, {
    required double weightKg,
    double? bodyFatPct,
  }) async {
    final id = _uuid.v4();
    final batch = _db.batch();
    batch.set(
      _db.collection(FirestorePaths.weightLogs(uid)).doc(id),
      FirestoreSafety.sanitizeMap({
        'weight_kg': weightKg,
        'body_fat_pct': ?bodyFatPct,
        'logged_at': FieldValue.serverTimestamp(),
      }),
    );
    batch.set(
      _db.doc(FirestorePaths.profileMain(uid)),
      FirestoreSafety.atomicIncrements({
        'total_xp': RpgEngine.weightLogVitXp,
        'gold': RpgEngine.weightLogGold,
      }),
      SetOptions(merge: true),
    );
    batch.set(
      _db.doc(FirestorePaths.stat(uid, 'VIT')),
      FirestoreSafety.atomicIncrements({'xp': RpgEngine.weightLogVitXp}),
      SetOptions(merge: true),
    );
    await batch.commit();
  }
}

class DemoHealthRepository implements HealthRepository {
  DemoHealthRepository(this._store, this._notifications);

  final DemoDataStore _store;
  final NotificationService _notifications;

  @override
  Stream<List<VaccineRecord>> watchVaccines(String uid) =>
      _store.watchVaccines();

  @override
  Stream<List<HealthRecord>> watchHealthRecords(String uid) =>
      _store.watchHealthRecords();

  @override
  Stream<List<WeightSnapshot>> watchWeightLogs(String uid) =>
      _store.watchAllWeightLogs();

  @override
  Future<void> saveVaccine(
    String uid, {
    String? id,
    required String vaccineName,
    required int doseNumber,
    required DateTime dateTaken,
    DateTime? nextDueDate,
    String clinicNotes = '',
    String? driveFileId,
  }) async {
    final saved = _store.saveVaccine(
      id: id,
      vaccineName: vaccineName,
      doseNumber: doseNumber,
      dateTaken: dateTaken,
      nextDueDate: nextDueDate,
      clinicNotes: clinicNotes,
      driveFileId: driveFileId,
    );
    final calId = 'vaccine_${saved.id}';
    if (nextDueDate != null) {
      await _notifications.scheduleReminder(
        eventKey: calId,
        title: 'Vaccine Booster Due: ${saved.vaccineName}',
        body: 'Dose ${saved.doseNumber + 1} booster reminder.',
        scheduledAt: DateTime(
          nextDueDate.year,
          nextDueDate.month,
          nextDueDate.day,
          9,
          0,
        ),
        notifyBeforeMins: 1440,
      );
    } else {
      await _notifications.cancelReminder(calId);
    }
  }

  @override
  Future<void> deleteVaccine(String uid, String id) async {
    _store.softDeleteVaccine(id);
    await _notifications.cancelReminder('vaccine_$id');
  }

  @override
  Future<void> saveHealthRecord(
    String uid, {
    String? id,
    required String title,
    required String category,
    required DateTime recordDate,
    String notes = '',
    String? driveFileId,
  }) async {
    _store.saveHealthRecord(
      id: id,
      title: title,
      category: category,
      recordDate: recordDate,
      notes: notes,
      driveFileId: driveFileId,
    );
  }

  @override
  Future<void> deleteHealthRecord(String uid, String id) async {
    _store.softDeleteHealthRecord(id);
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
