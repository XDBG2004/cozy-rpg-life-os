import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

enum DiaryEntryType { activity, goodThing, review }

enum ReviewSection { wentWell, improve, tomorrow }

extension ReviewSectionLabels on ReviewSection {
  String get firestoreValue => switch (this) {
    ReviewSection.wentWell => 'went_well',
    ReviewSection.improve => 'improve',
    ReviewSection.tomorrow => 'tomorrow',
  };

  String get title => switch (this) {
    ReviewSection.wentWell => 'Went Well • 做得好的',
    ReviewSection.improve => 'Improve • 可改进的',
    ReviewSection.tomorrow => 'Tomorrow • 明日计划',
  };

  String get shortLabel => switch (this) {
    ReviewSection.wentWell => 'Went Well',
    ReviewSection.improve => 'Improve',
    ReviewSection.tomorrow => 'Tomorrow',
  };
}

/// Daily reflection metadata mapped to `users/{uid}/diary_days/{YYYY-MM-DD}`.
@immutable
class DiaryDayRecord {
  const DiaryDayRecord({
    required this.dateKey,
    this.mood,
    this.energy,
    this.sleepHours,
    this.goodThingsBonusClaimed = false,
    this.reviewBonusClaimed = false,
    this.updatedAt,
  });

  final String dateKey;
  final int? mood;
  final int? energy;
  final double? sleepHours;
  final bool goodThingsBonusClaimed;
  final bool reviewBonusClaimed;
  final DateTime? updatedAt;

  DiaryDayRecord copyWith({
    int? mood,
    int? energy,
    double? sleepHours,
    bool? goodThingsBonusClaimed,
    bool? reviewBonusClaimed,
    DateTime? updatedAt,
  }) {
    return DiaryDayRecord(
      dateKey: dateKey,
      mood: mood ?? this.mood,
      energy: energy ?? this.energy,
      sleepHours: sleepHours ?? this.sleepHours,
      goodThingsBonusClaimed:
          goodThingsBonusClaimed ?? this.goodThingsBonusClaimed,
      reviewBonusClaimed: reviewBonusClaimed ?? this.reviewBonusClaimed,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory DiaryDayRecord.fromFirestore(
    String dateKey,
    Map<String, dynamic> map,
  ) {
    return DiaryDayRecord(
      dateKey: dateKey,
      mood: (map['mood'] as num?)?.toInt(),
      energy: (map['energy'] as num?)?.toInt(),
      sleepHours: (map['sleep_hours'] as num?)?.toDouble(),
      goodThingsBonusClaimed: map['good_things_bonus_claimed'] == true,
      reviewBonusClaimed: map['review_bonus_claimed'] == true,
      updatedAt: _parseDiaryDate(map['updated_at']),
    );
  }
}

/// Append-only UUID reflection block mapped to `users/{uid}/diary_entries/{entry_id}`.
///
/// Offline edits on Mobile and PC each create unique UUID docs so they merge
/// cleanly without overwriting each other (AGENTS.md Section 5).
@immutable
class DiaryEntry {
  const DiaryEntry({
    required this.id,
    required this.date,
    required this.entryType,
    required this.content,
    required this.createdAt,
    required this.deviceTag,
    this.reviewSection,
    this.deletedAt,
  });

  final String id;
  final String date; // YYYY-MM-DD
  final DiaryEntryType entryType;
  final String content;
  final ReviewSection? reviewSection;
  final DateTime createdAt;
  final String deviceTag;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  DiaryEntry copyWith({
    String? content,
    DateTime? deletedAt,
  }) {
    return DiaryEntry(
      id: id,
      date: date,
      entryType: entryType,
      content: content ?? this.content,
      reviewSection: reviewSection,
      createdAt: createdAt,
      deviceTag: deviceTag,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  factory DiaryEntry.fromFirestore(String id, Map<String, dynamic> map) {
    return DiaryEntry(
      id: id,
      date: (map['date'] as String?) ?? '',
      entryType: _parseEntryType(map['entry_type'] as String?),
      content: (map['content'] as String?) ?? '',
      reviewSection: _parseReviewSection(map['review_section'] as String?),
      createdAt: _parseDiaryDate(map['created_at']) ?? DateTime.now(),
      deviceTag: (map['device_tag'] as String?) ?? 'unknown',
      deletedAt: _parseDiaryDate(map['deleted_at']),
    );
  }

  Map<String, dynamic> toFirestoreMap() => <String, dynamic>{
    'date': date,
    'entry_type': switch (entryType) {
      DiaryEntryType.activity => 'activity',
      DiaryEntryType.goodThing => 'good_thing',
      DiaryEntryType.review => 'review',
    },
    'content': content,
    if (reviewSection != null) 'review_section': reviewSection!.firestoreValue,
    'device_tag': deviceTag,
  };
}

String currentDeviceTag() {
  if (kIsWeb) return 'web';
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.windows => 'windows',
    TargetPlatform.iOS => 'ios',
    TargetPlatform.macOS => 'macos',
    TargetPlatform.linux => 'linux',
    TargetPlatform.fuchsia => 'fuchsia',
  };
}

DateTime? _parseDiaryDate(dynamic raw) {
  if (raw is Timestamp) return raw.toDate();
  if (raw is String) return DateTime.tryParse(raw);
  return null;
}

DiaryEntryType _parseEntryType(String? raw) {
  return switch (raw) {
    'good_thing' => DiaryEntryType.goodThing,
    'review' => DiaryEntryType.review,
    _ => DiaryEntryType.activity,
  };
}

ReviewSection? _parseReviewSection(String? raw) {
  return switch (raw) {
    'went_well' => ReviewSection.wentWell,
    'improve' => ReviewSection.improve,
    'tomorrow' => ReviewSection.tomorrow,
    _ => null,
  };
}
