import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// Metadata for a user attachment stored in Google Drive (`drive.file` /
/// `appDataFolder`) — e.g., vaccine cards, medical PDFs, diary photos, backups.
@immutable
class DriveAttachment {
  const DriveAttachment({
    required this.driveFileId,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
    required this.uploadedAt,
    required this.category,
  });

  final String driveFileId;
  final String fileName;
  final String mimeType;
  final int sizeBytes;
  final DateTime uploadedAt;
  final String category;
}

@immutable
class DriveBackupReceipt {
  const DriveBackupReceipt({
    required this.driveFileId,
    required this.createdAt,
    required this.byteLength,
  });

  final String driveFileId;
  final DateTime createdAt;
  final int byteLength;
}

/// Clean interface for Google Drive file attachments & optional JSON backups.
///
/// Health, Diary, and Settings widgets depend ONLY on this abstraction so the
/// real Google Drive REST (`drive.file` / `appDataFolder`) implementation can
/// be plugged in without touching feature UI code.
abstract interface class DriveAttachmentService {
  bool get isConnected;

  Future<DriveAttachment> uploadAttachment({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String category,
  });

  Future<DriveAttachment?> getAttachmentMetadata(String driveFileId);

  Future<void> deleteAttachment(String driveFileId);

  Future<DriveBackupReceipt> exportJsonBackup(String jsonPayload);
}

/// Placeholder in-memory implementation used until Google Drive OAuth scopes
/// (`drive.file` / `appDataFolder`) are wired.
class PlaceholderDriveAttachmentService implements DriveAttachmentService {
  PlaceholderDriveAttachmentService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;
  final Map<String, DriveAttachment> _mockStore = <String, DriveAttachment>{};

  @override
  bool get isConnected => false;

  @override
  Future<DriveAttachment> uploadAttachment({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required String category,
  }) async {
    final id = 'local_drive_placeholder_${_uuid.v4()}';
    final attachment = DriveAttachment(
      driveFileId: id,
      fileName: fileName,
      mimeType: mimeType,
      sizeBytes: bytes.length,
      uploadedAt: DateTime.now(),
      category: category,
    );
    _mockStore[id] = attachment;
    return attachment;
  }

  @override
  Future<DriveAttachment?> getAttachmentMetadata(String driveFileId) async {
    return _mockStore[driveFileId];
  }

  @override
  Future<void> deleteAttachment(String driveFileId) async {
    _mockStore.remove(driveFileId);
  }

  @override
  Future<DriveBackupReceipt> exportJsonBackup(String jsonPayload) async {
    return DriveBackupReceipt(
      driveFileId: 'local_backup_placeholder_${_uuid.v4()}',
      createdAt: DateTime.now(),
      byteLength: jsonPayload.length,
    );
  }
}

final driveAttachmentServiceProvider = Provider<DriveAttachmentService>((ref) {
  return PlaceholderDriveAttachmentService();
});
