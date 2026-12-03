import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

enum CalendarEventType { appointment, birthday, vaccine, custom }

/// Source type for items rendered inside the Unified Calendar Timeline.
enum TimelineSource {
  appointment,
  birthday,
  vaccine,
  custom,
  taskLog,
  diaryActivity,
}

/// Calendar event mapped to `users/{uid}/calendar_events/{id}`.
@immutable
class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.startAt,
    required this.eventType,
    required this.colorHex,
    this.endAt,
    this.isRecurringYearly = false,
    this.birthYear,
    this.notifyBeforeMins,
    this.sourceId,
    this.deletedAt,
  });

  final String id;
  final String title;
  final DateTime startAt;
  final DateTime? endAt;
  final CalendarEventType eventType;
  final bool isRecurringYearly;
  final int? birthYear;
  final int? notifyBeforeMins;
  final String? sourceId;
  final String colorHex;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  /// Checks whether this event occurs on [day], supporting yearly recurrence
  /// (including Feb 29 birthdays falling on Feb 28 in non-leap years).
  bool occursOnDate(DateTime day) {
    if (!isRecurringYearly) {
      return startAt.year == day.year &&
          startAt.month == day.month &&
          startAt.day == day.day;
    }
    final isLeap =
        (day.year % 4 == 0 && day.year % 100 != 0) || (day.year % 400 == 0);
    final targetDay = (startAt.month == 2 && startAt.day == 29 && !isLeap)
        ? 28
        : startAt.day;
    return startAt.month == day.month && targetDay == day.day;
  }

  /// Auto-calculates turning age for yearly birthdays on a given [year].
  int? turningAgeInYear(int year) {
    if (eventType != CalendarEventType.birthday || birthYear == null) {
      return null;
    }
    final age = year - birthYear!;
    return age >= 0 ? age : null;
  }

  CalendarEvent copyWith({
    String? title,
    DateTime? startAt,
    DateTime? endAt,
    CalendarEventType? eventType,
    bool? isRecurringYearly,
    int? birthYear,
    int? notifyBeforeMins,
    String? sourceId,
    String? colorHex,
    DateTime? deletedAt,
  }) {
    return CalendarEvent(
      id: id,
      title: title ?? this.title,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      eventType: eventType ?? this.eventType,
      isRecurringYearly: isRecurringYearly ?? this.isRecurringYearly,
      birthYear: birthYear ?? this.birthYear,
      notifyBeforeMins: notifyBeforeMins ?? this.notifyBeforeMins,
      sourceId: sourceId ?? this.sourceId,
      colorHex: colorHex ?? this.colorHex,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  factory CalendarEvent.fromFirestore(String id, Map<String, dynamic> map) {
    return CalendarEvent(
      id: id,
      title: (map['title'] as String?) ?? '',
      startAt: _parseCalDate(map['start_at']) ?? DateTime.now(),
      endAt: _parseCalDate(map['end_at']),
      eventType: _parseEventType(map['event_type'] as String?),
      isRecurringYearly: map['is_recurring_yearly'] == true,
      birthYear: (map['birth_year'] as num?)?.toInt(),
      notifyBeforeMins: (map['notify_before_mins'] as num?)?.toInt(),
      sourceId: map['source_id'] as String?,
      colorHex: (map['color_hex'] as String?) ?? '#285896',
      deletedAt: _parseCalDate(map['deleted_at']),
    );
  }

  Map<String, dynamic> toFirestoreMap() => <String, dynamic>{
    'title': title,
    'start_at': startAt.toIso8601String(),
    if (endAt != null) 'end_at': endAt!.toIso8601String(),
    'event_type': eventType.name,
    'is_recurring_yearly': isRecurringYearly,
    'birth_year': ?birthYear,
    'notify_before_mins': ?notifyBeforeMins,
    'source_id': ?sourceId,
    'color_hex': colorHex,
  };
}

/// Unified Calendar Timeline entry aggregating Calendar Events, Birthdays,
/// Vaccine Boosters, Completed Tasks, and Diary Activities.
@immutable
class UnifiedTimelineItem {
  const UnifiedTimelineItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.source,
    required this.timestamp,
    this.badgeText,
    this.deletableEventId,
  });

  final String id;
  final String title;
  final String subtitle;
  final TimelineSource source;
  final DateTime timestamp;
  final String? badgeText;
  final String? deletableEventId;
}

DateTime? _parseCalDate(dynamic raw) {
  if (raw is Timestamp) return raw.toDate();
  if (raw is String) return DateTime.tryParse(raw);
  return null;
}

CalendarEventType _parseEventType(String? raw) {
  return switch (raw) {
    'birthday' => CalendarEventType.birthday,
    'vaccine' => CalendarEventType.vaccine,
    'custom' => CalendarEventType.custom,
    _ => CalendarEventType.appointment,
  };
}
