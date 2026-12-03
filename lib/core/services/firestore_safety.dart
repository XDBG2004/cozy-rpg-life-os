import 'package:cloud_firestore/cloud_firestore.dart';

/// Enforces AGENTS.md Section 5 offline-first & Windows Firestore safety rules.
///
/// Windows Firestore C++ SDK throws hard errors if empty-string (`""`) or
/// double-underscore reserved (`__...__`) map keys are written to documents.
abstract final class FirestoreSafety {
  static bool isUnsafeKey(String key) {
    if (key.trim().isEmpty) return true;
    if (key.startsWith('__') && key.endsWith('__')) return true;
    return false;
  }

  /// Recursively removes unsafe keys (`""` or `__reserved__`) from maps and
  /// nested maps/lists before any Firestore write.
  static Map<String, dynamic> sanitizeMap(Map<String, dynamic> input) {
    final sanitized = <String, dynamic>{};
    for (final entry in input.entries) {
      if (isUnsafeKey(entry.key)) {
        continue;
      }
      sanitized[entry.key] = _sanitizeValue(entry.value);
    }
    return sanitized;
  }

  /// Throws an [ArgumentError] if any key in [input] (at any nesting depth)
  /// violates Windows Firestore key safety rules.
  static void assertSafeMap(Map<String, dynamic> input) {
    for (final entry in input.entries) {
      if (isUnsafeKey(entry.key)) {
        throw ArgumentError.value(
          entry.key,
          'key',
          'Firestore map keys must not be empty or __reserved__.',
        );
      }
      _assertSafeValue(entry.value);
    }
  }

  static dynamic _sanitizeValue(dynamic value) {
    if (value is Map<String, dynamic>) {
      return sanitizeMap(value);
    }
    if (value is Map) {
      return sanitizeMap(
        value.map((k, v) => MapEntry(k.toString(), v)),
      );
    }
    if (value is List) {
      return value.map(_sanitizeValue).toList(growable: false);
    }
    return value;
  }

  static void _assertSafeValue(dynamic value) {
    if (value is Map<String, dynamic>) {
      assertSafeMap(value);
    } else if (value is Map) {
      assertSafeMap(value.map((k, v) => MapEntry(k.toString(), v)));
    } else if (value is List) {
      for (final item in value) {
        _assertSafeValue(item);
      }
    }
  }

  /// Builds an atomic counter increment payload (`FieldValue.increment`).
  static Map<String, dynamic> atomicIncrements(
    Map<String, num> deltas, {
    bool touchUpdatedAt = true,
  }) {
    final payload = <String, dynamic>{
      for (final entry in deltas.entries)
        if (!isUnsafeKey(entry.key))
          entry.key: FieldValue.increment(entry.value),
    };
    if (touchUpdatedAt) {
      payload['updated_at'] = FieldValue.serverTimestamp();
    }
    return payload;
  }

  /// Builds a conflict-safe soft-delete patch using `deleted_at`.
  static Map<String, dynamic> softDeletePatch() => <String, dynamic>{
    'deleted_at': FieldValue.serverTimestamp(),
    'updated_at': FieldValue.serverTimestamp(),
  };
}
