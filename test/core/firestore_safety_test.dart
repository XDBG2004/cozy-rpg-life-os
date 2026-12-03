import 'dart:typed_data';

import 'package:cozy_rpg_life_os/core/services/drive_attachment_service.dart';
import 'package:cozy_rpg_life_os/core/services/firestore_safety.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FirestoreSafety (Windows Firestore key safety)', () {
    test('detects empty and __reserved__ keys', () {
      expect(FirestoreSafety.isUnsafeKey(''), isTrue);
      expect(FirestoreSafety.isUnsafeKey('   '), isTrue);
      expect(FirestoreSafety.isUnsafeKey('__name__'), isTrue);
      expect(FirestoreSafety.isUnsafeKey('__reserved__'), isTrue);

      expect(FirestoreSafety.isUnsafeKey('display_name'), isFalse);
      expect(FirestoreSafety.isUnsafeKey('__prefix_only'), isFalse);
      expect(FirestoreSafety.isUnsafeKey('suffix_only__'), isFalse);
    });

    test('sanitizeMap recursively removes unsafe keys in maps and lists', () {
      final raw = <String, dynamic>{
        'title': 'Morning Run',
        '': 'invalid_empty',
        '__reserved__': 'invalid_reserved',
        'nested': <String, dynamic>{
          'ok': 123,
          '': 'bad_nested',
          '__meta__': 'bad_meta',
        },
        'items': <dynamic>[
          <String, dynamic>{'name': 'valid', '': 'strip_me'},
          'plain_string',
        ],
      };

      final clean = FirestoreSafety.sanitizeMap(raw);

      expect(clean.containsKey(''), isFalse);
      expect(clean.containsKey('__reserved__'), isFalse);
      expect(clean['title'], 'Morning Run');

      final nested = clean['nested'] as Map<String, dynamic>;
      expect(nested, {'ok': 123});

      final items = clean['items'] as List<dynamic>;
      expect(items[0], {'name': 'valid'});
      expect(items[1], 'plain_string');
    });

    test('assertSafeMap throws ArgumentError on unsafe nested keys', () {
      expect(
        () => FirestoreSafety.assertSafeMap({
          'valid': {'__reserved__': 1},
        }),
        throwsArgumentError,
      );

      expect(
        () => FirestoreSafety.assertSafeMap({
          'valid': {'ok': 'yes'},
        }),
        returnsNormally,
      );
    });
  });

  group('PlaceholderDriveAttachmentService', () {
    test('supports upload, metadata lookup, backup, and delete', () async {
      final service = PlaceholderDriveAttachmentService();
      expect(service.isConnected, isFalse);

      final uploaded = await service.uploadAttachment(
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        fileName: 'vaccine_card.pdf',
        mimeType: 'application/pdf',
        category: 'vaccine',
      );

      expect(uploaded.fileName, 'vaccine_card.pdf');
      expect(uploaded.sizeBytes, 4);

      final fetched = await service.getAttachmentMetadata(uploaded.driveFileId);
      expect(fetched?.driveFileId, uploaded.driveFileId);

      final backup = await service.exportJsonBackup('{"version":1}');
      expect(backup.byteLength, '{"version":1}'.length);

      await service.deleteAttachment(uploaded.driveFileId);
      expect(await service.getAttachmentMetadata(uploaded.driveFileId), isNull);
    });
  });
}
