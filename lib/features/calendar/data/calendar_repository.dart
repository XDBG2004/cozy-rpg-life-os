import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/demo_data_store.dart';
import '../../../core/services/firestore_safety.dart';
import '../../../core/services/notification_service.dart';
import '../domain/calendar_models.dart';

/// Data layer contract for `users/{uid}/calendar_events/{id}` with notification
/// scheduling on Android & Windows.
abstract interface class CalendarRepository {
  Stream<List<CalendarEvent>> watchEvents(String uid);

  Future<void> saveEvent(
    String uid, {
    String? id,
    required String title,
    required DateTime startAt,
    DateTime? endAt,
    required CalendarEventType eventType,
    bool isRecurringYearly = false,
    int? birthYear,
    int? notifyBeforeMins,
    String? sourceId,
    String colorHex = '#285896',
  });

  Future<void> deleteEvent(String uid, String id);
}

class FirestoreCalendarRepository implements CalendarRepository {
  FirestoreCalendarRepository({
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
  Stream<List<CalendarEvent>> watchEvents(String uid) {
    return _db
        .collection(FirestorePaths.calendarEvents(uid))
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => CalendarEvent.fromFirestore(d.id, d.data()))
              .where((e) => !e.isDeleted)
              .toList(growable: false),
        );
  }

  @override
  Future<void> saveEvent(
    String uid, {
    String? id,
    required String title,
    required DateTime startAt,
    DateTime? endAt,
    required CalendarEventType eventType,
    bool isRecurringYearly = false,
    int? birthYear,
    int? notifyBeforeMins,
    String? sourceId,
    String colorHex = '#285896',
  }) async {
    final eventId = id ?? _uuid.v4();
    final recurring =
        isRecurringYearly || eventType == CalendarEventType.birthday;
    final event = CalendarEvent(
      id: eventId,
      title: title.trim(),
      startAt: startAt,
      endAt: endAt,
      eventType: eventType,
      isRecurringYearly: recurring,
      birthYear: birthYear,
      notifyBeforeMins: notifyBeforeMins,
      sourceId: sourceId,
      colorHex: colorHex,
    );

    await _db.collection(FirestorePaths.calendarEvents(uid)).doc(eventId).set(
      FirestoreSafety.sanitizeMap({
        ...event.toFirestoreMap(),
        'updated_at': FieldValue.serverTimestamp(),
      }),
      SetOptions(merge: true),
    );

    if (notifyBeforeMins != null) {
      await notifications.scheduleReminder(
        eventKey: eventId,
        title: event.title,
        body: eventType == CalendarEventType.birthday
            ? 'Yearly birthday reminder!'
            : 'Upcoming chronicle event.',
        scheduledAt: startAt,
        notifyBeforeMins: notifyBeforeMins,
        yearlyRecurring: recurring,
      );
    } else {
      await notifications.cancelReminder(eventId);
    }
  }

  @override
  Future<void> deleteEvent(String uid, String id) async {
    await _db
        .collection(FirestorePaths.calendarEvents(uid))
        .doc(id)
        .set(FirestoreSafety.softDeletePatch(), SetOptions(merge: true));
    await notifications.cancelReminder(id);
  }
}

class DemoCalendarRepository implements CalendarRepository {
  DemoCalendarRepository(this._store, this._notifications);

  final DemoDataStore _store;
  final NotificationService _notifications;

  @override
  Stream<List<CalendarEvent>> watchEvents(String uid) =>
      _store.watchCalendarEvents();

  @override
  Future<void> saveEvent(
    String uid, {
    String? id,
    required String title,
    required DateTime startAt,
    DateTime? endAt,
    required CalendarEventType eventType,
    bool isRecurringYearly = false,
    int? birthYear,
    int? notifyBeforeMins,
    String? sourceId,
    String colorHex = '#285896',
  }) async {
    final saved = _store.saveCalendarEvent(
      id: id,
      title: title,
      startAt: startAt,
      endAt: endAt,
      eventType: eventType,
      isRecurringYearly: isRecurringYearly,
      birthYear: birthYear,
      notifyBeforeMins: notifyBeforeMins,
      sourceId: sourceId,
      colorHex: colorHex,
    );

    if (notifyBeforeMins != null) {
      await _notifications.scheduleReminder(
        eventKey: saved.id,
        title: saved.title,
        body: eventType == CalendarEventType.birthday
            ? 'Yearly birthday reminder!'
            : 'Upcoming chronicle event.',
        scheduledAt: startAt,
        notifyBeforeMins: notifyBeforeMins,
        yearlyRecurring: saved.isRecurringYearly,
      );
    }
  }

  @override
  Future<void> deleteEvent(String uid, String id) async {
    _store.softDeleteCalendarEvent(id);
    await _notifications.cancelReminder(id);
  }
}
