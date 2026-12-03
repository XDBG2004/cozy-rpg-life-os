import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/demo_data_store.dart';
import '../../../core/services/drive_attachment_service.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../../core/services/notification_service.dart';
import '../../status/domain/status_models.dart';
import '../data/health_repository.dart';
import '../domain/health_models.dart';

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  final bootstrap = ref.watch(firebaseBootstrapProvider);
  final user = ref.watch(currentUserProvider);
  final notifications = ref.watch(notificationServiceProvider);

  if (!bootstrap.isConfigured || user == null || user.isDemo) {
    return DemoHealthRepository(
      ref.watch(demoDataStoreProvider),
      notifications,
    );
  }
  return FirestoreHealthRepository(notifications: notifications);
});

final vaccinesStreamProvider = StreamProvider<List<VaccineRecord>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;
  return ref.watch(healthRepositoryProvider).watchVaccines(uid);
});

final healthRecordsStreamProvider = StreamProvider<List<HealthRecord>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;
  return ref.watch(healthRepositoryProvider).watchHealthRecords(uid);
});

final weightLogsStreamProvider = StreamProvider<List<WeightSnapshot>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;
  return ref.watch(healthRepositoryProvider).watchWeightLogs(uid);
});

class HealthActions {
  HealthActions(this._ref);

  final Ref _ref;

  String get _uid =>
      _ref.read(currentUserProvider)?.uid ?? AppUser.demoAdventurer.uid;

  HealthRepository get _repo => _ref.read(healthRepositoryProvider);
  DriveAttachmentService get _drive => _ref.read(driveAttachmentServiceProvider);

  Future<void> saveVaccine({
    String? id,
    required String vaccineName,
    required int doseNumber,
    required DateTime dateTaken,
    DateTime? nextDueDate,
    String clinicNotes = '',
    String? driveFileId,
  }) => _repo.saveVaccine(
    _uid,
    id: id,
    vaccineName: vaccineName,
    doseNumber: doseNumber,
    dateTaken: dateTaken,
    nextDueDate: nextDueDate,
    clinicNotes: clinicNotes,
    driveFileId: driveFileId,
  );

  Future<void> deleteVaccine(String id) => _repo.deleteVaccine(_uid, id);

  Future<void> saveHealthRecord({
    String? id,
    required String title,
    required String category,
    required DateTime recordDate,
    String notes = '',
    String? driveFileId,
  }) => _repo.saveHealthRecord(
    _uid,
    id: id,
    title: title,
    category: category,
    recordDate: recordDate,
    notes: notes,
    driveFileId: driveFileId,
  );

  Future<void> deleteHealthRecord(String id) =>
      _repo.deleteHealthRecord(_uid, id);

  Future<void> logWeight({required double weightKg, double? bodyFatPct}) =>
      _repo.logWeight(_uid, weightKg: weightKg, bodyFatPct: bodyFatPct);

  /// Demonstrates the Google Drive attachment interface cleanly on medical docs.
  Future<DriveAttachment> attachPlaceholderFile({
    required String fileName,
    required String category,
  }) {
    return _drive.uploadAttachment(
      bytes: Uint8List.fromList(fileName.codeUnits),
      fileName: fileName,
      mimeType: 'application/pdf',
      category: category,
    );
  }
}

final healthActionsProvider = Provider<HealthActions>(
  (ref) => HealthActions(ref),
);
