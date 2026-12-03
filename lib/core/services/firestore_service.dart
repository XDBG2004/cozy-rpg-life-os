import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../constants/app_constants.dart';
import 'auth_service.dart';
import 'firebase_bootstrap.dart';
import 'firestore_safety.dart';

enum SyncState { synced, syncing, offlineQueued, demoMode }

@immutable
class SyncStatus {
  const SyncStatus({
    required this.state,
    required this.detail,
  });

  final SyncState state;
  final String detail;

  static const SyncStatus demoMode = SyncStatus(
    state: SyncState.demoMode,
    detail:
        'Local Demo Mode active. Connect Firebase via flutterfire configure for live cloud sync.',
  );

  static const SyncStatus synced = SyncStatus(
    state: SyncState.synced,
    detail: 'All scrolls and XP counters are synced with Cloud Firestore.',
  );

  static const SyncStatus syncing = SyncStatus(
    state: SyncState.syncing,
    detail: 'Syncing pending changes to Cloud Firestore...',
  );

  static const SyncStatus offlineQueued = SyncStatus(
    state: SyncState.offlineQueued,
    detail:
        'Offline cache active — your changes are queued safely and will merge automatically.',
  );
}

/// Tracks live Cloud Firestore sync state (`Synced`, `Syncing`, `Offline Queued`,
/// or `Demo Mode`) using snapshot metadata and `snapshotsInSync()`.
class SyncStatusNotifier extends Notifier<SyncStatus> {
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _docSub;
  StreamSubscription<void>? _syncSub;

  @override
  SyncStatus build() {
    final bootstrap = ref.watch(firebaseBootstrapProvider);
    final user = ref.watch(currentUserProvider);

    ref.onDispose(_cancelSubscriptions);
    _cancelSubscriptions();

    if (!bootstrap.isConfigured || user == null || user.isDemo) {
      return SyncStatus.demoMode;
    }

    final db = FirebaseFirestore.instance;

    _syncSub = db.snapshotsInSync().listen((_) {
      if (state.state == SyncState.syncing) {
        state = SyncStatus.synced;
      }
    });

    _docSub = db
        .doc(FirestorePaths.profileMain(user.uid))
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snapshot) {
            final meta = snapshot.metadata;
            if (meta.hasPendingWrites && meta.isFromCache) {
              state = SyncStatus.offlineQueued;
            } else if (meta.hasPendingWrites) {
              state = SyncStatus.syncing;
            } else if (meta.isFromCache) {
              state = const SyncStatus(
                state: SyncState.offlineQueued,
                detail:
                    'Viewing offline cached data. Cloud updates will sync when back online.',
              );
            } else {
              state = SyncStatus.synced;
            }
          },
          onError: (_) {
            state = SyncStatus.offlineQueued;
          },
        );

    return SyncStatus.syncing;
  }

  void _cancelSubscriptions() {
    _docSub?.cancel();
    _docSub = null;
    _syncSub?.cancel();
    _syncSub = null;
  }
}

final syncStatusProvider = NotifierProvider<SyncStatusNotifier, SyncStatus>(
  SyncStatusNotifier.new,
);

/// Conflict-safe Cloud Firestore repository base obeying AGENTS.md Section 5:
/// - Atomic counters via `FieldValue.increment`
/// - UUID append-only logs
/// - Field-level `.set(..., SetOptions(merge: true))` / `.update(...)`
/// - Soft deletes via `deleted_at`
/// - Windows-safe map key sanitization
class SafeFirestoreService {
  SafeFirestoreService({FirebaseFirestore? firestore, Uuid? uuid})
    : _firestoreOverride = firestore,
      _uuid = uuid ?? const Uuid();

  final FirebaseFirestore? _firestoreOverride;
  final Uuid _uuid;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  /// Field-level merge update on metadata docs (e.g., `diary_days/{YYYY-MM-DD}`).
  Future<void> setMerge(String path, Map<String, dynamic> fields) async {
    final safe = FirestoreSafety.sanitizeMap({
      ...fields,
      'updated_at': FieldValue.serverTimestamp(),
    });
    await _db.doc(path).set(safe, SetOptions(merge: true));
  }

  /// Atomic counter increment on totals (`total_xp`, `gold`, `stats/{key}.xp`).
  Future<void> incrementCounters(
    String docPath,
    Map<String, num> deltas,
  ) async {
    final payload = FirestoreSafety.atomicIncrements(deltas);
    await _db.doc(docPath).set(payload, SetOptions(merge: true));
  }

  /// Append-only UUID log document (activities, 复盘, 3件好事, task_logs, weight_logs).
  Future<String> appendLog(
    String collectionPath,
    Map<String, dynamic> fields, {
    String? explicitId,
  }) async {
    final id = explicitId ?? _uuid.v4();
    final safe = FirestoreSafety.sanitizeMap({
      ...fields,
      'created_at': FieldValue.serverTimestamp(),
    });
    await _db.collection(collectionPath).doc(id).set(safe);
    return id;
  }

  /// Soft-delete a document by recording `deleted_at` instead of hard deletion.
  Future<void> softDelete(String docPath) async {
    await _db.doc(docPath).set(
      FirestoreSafety.softDeletePatch(),
      SetOptions(merge: true),
    );
  }
}

final safeFirestoreServiceProvider = Provider<SafeFirestoreService>((ref) {
  return SafeFirestoreService();
});
