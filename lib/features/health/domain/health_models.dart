import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Vaccine Record mapped to `users/{uid}/vaccine_records/{id}`.
///
/// When [nextDueDate] is set, saving auto-creates/updates a linked
/// `calendar_events` entry (`event_type: 'vaccine'`, `source_id: id`) and
/// schedules a local notification.
@immutable
class VaccineRecord {
  const VaccineRecord({
    required this.id,
    required this.vaccineName,
    required this.doseNumber,
    required this.dateTaken,
    this.nextDueDate,
    this.clinicNotes = '',
    this.driveFileId,
    this.deletedAt,
  });

  final String id;
  final String vaccineName;
  final int doseNumber;
  final DateTime dateTaken;
  final DateTime? nextDueDate;
  final String clinicNotes;
  final String? driveFileId;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  VaccineRecord copyWith({
    String? vaccineName,
    int? doseNumber,
    DateTime? dateTaken,
    DateTime? nextDueDate,
    bool clearNextDueDate = false,
    String? clinicNotes,
    String? driveFileId,
    DateTime? deletedAt,
  }) {
    return VaccineRecord(
      id: id,
      vaccineName: vaccineName ?? this.vaccineName,
      doseNumber: doseNumber ?? this.doseNumber,
      dateTaken: dateTaken ?? this.dateTaken,
      nextDueDate: clearNextDueDate ? null : (nextDueDate ?? this.nextDueDate),
      clinicNotes: clinicNotes ?? this.clinicNotes,
      driveFileId: driveFileId ?? this.driveFileId,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  factory VaccineRecord.fromFirestore(String id, Map<String, dynamic> map) {
    return VaccineRecord(
      id: id,
      vaccineName: (map['vaccine_name'] as String?) ?? '',
      doseNumber: (map['dose_number'] as num?)?.toInt() ?? 1,
      dateTaken: _parseHealthDate(map['date_taken']) ?? DateTime.now(),
      nextDueDate: _parseHealthDate(map['next_due_date']),
      clinicNotes: (map['clinic_notes'] as String?) ?? '',
      driveFileId: map['drive_file_id'] as String?,
      deletedAt: _parseHealthDate(map['deleted_at']),
    );
  }

  Map<String, dynamic> toFirestoreMap() => <String, dynamic>{
    'vaccine_name': vaccineName,
    'dose_number': doseNumber,
    'date_taken': dateTaken.toIso8601String(),
    if (nextDueDate != null) 'next_due_date': nextDueDate!.toIso8601String(),
    'clinic_notes': clinicNotes,
    'drive_file_id': ?driveFileId,
  };
}

/// Medical / Health Record mapped to `users/{uid}/health_records/{id}`.
@immutable
class HealthRecord {
  const HealthRecord({
    required this.id,
    required this.title,
    required this.category,
    required this.recordDate,
    this.notes = '',
    this.driveFileId,
    this.deletedAt,
  });

  final String id;
  final String title;
  final String category; // Checkup | Lab | Dental | Medication | Other
  final DateTime recordDate;
  final String notes;
  final String? driveFileId;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  HealthRecord copyWith({
    String? title,
    String? category,
    DateTime? recordDate,
    String? notes,
    String? driveFileId,
    DateTime? deletedAt,
  }) {
    return HealthRecord(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      recordDate: recordDate ?? this.recordDate,
      notes: notes ?? this.notes,
      driveFileId: driveFileId ?? this.driveFileId,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  factory HealthRecord.fromFirestore(String id, Map<String, dynamic> map) {
    return HealthRecord(
      id: id,
      title: (map['title'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'Checkup',
      recordDate: _parseHealthDate(map['record_date']) ?? DateTime.now(),
      notes: (map['notes'] as String?) ?? '',
      driveFileId: map['drive_file_id'] as String?,
      deletedAt: _parseHealthDate(map['deleted_at']),
    );
  }

  Map<String, dynamic> toFirestoreMap() => <String, dynamic>{
    'title': title,
    'category': category,
    'record_date': recordDate.toIso8601String(),
    'notes': notes,
    'drive_file_id': ?driveFileId,
  };

  static const List<String> categories = [
    'Checkup',
    'Lab',
    'Dental',
    'Medication',
    'Other',
  ];
}

DateTime? _parseHealthDate(dynamic raw) {
  if (raw is Timestamp) return raw.toDate();
  if (raw is String) return DateTime.tryParse(raw);
  return null;
}
