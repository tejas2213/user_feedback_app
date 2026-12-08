import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:user_feedback_app/core/services/csv_export_service.dart';
import 'package:user_feedback_app/core/services/scoped_storage_service.dart';
import 'package:user_feedback_app/features/feedback/models/feedback_entry.dart';
import 'package:user_feedback_app/features/feedback/models/media_attachment.dart';

class _MockScopedStorageService extends Mock implements ScopedStorageService {}

void main() {
  setUpAll(() {
    registerFallbackValue(Uint8List(0));
  });

  test('formats CSV with exact 5 assignment headers and escaped values', () {
    final storage = _MockScopedStorageService();
    final service = CsvExportService(scopedStorageService: storage);

    final entries = [
      FeedbackEntry(
        id: 1,
        deviceOwnerName: 'Tejas',
        deviceOwnerEmail: 'tejas@remoteward.com',
        submitterName: 'Jane, Doe',
        submitterEmail: 'jane@example.com',
        submitterContact: '+1 555-0100',
        bugTitle: 'Crash on "Upload"',
        severity: BugSeverity.critical,
        bugDescription: 'Line 1\nLine 2 with, comma',
        userDevice: 'Samsung S24 (Android 15, SDK 35)',
        createdAt: DateTime(2026, 12, 7),
        attachments: const [
          MediaAttachment(
            type: MediaType.video,
            fileName: 'repro.mp4',
            localPath: '/tmp/repro.mp4',
            scopedStorageUri: 'content://media/external/downloads/55',
            displayPath: 'Downloads/UserFeedback/Media/repro.mp4',
            mimeType: 'video/mp4',
            sizeBytes: 120000,
          ),
        ],
      ),
    ];

    final csvContent = service.buildCsvContent(entries);
    final decoded = csv.decode(csvContent);

    expect(decoded.first, [
      'Device Owner',
      'User Details',
      'Bug/Issue',
      'User Device',
      'Description and Media Links',
    ]);
    expect(decoded[1][0], 'Tejas (tejas@remoteward.com)');
    expect(decoded[1][1], 'Jane, Doe | jane@example.com | +1 555-0100');
    expect(decoded[1][2], '[Critical] Crash on "Upload"');
    expect(decoded[1][3], 'Samsung S24 (Android 15, SDK 35)');
    expect(decoded[1][4], contains('Line 1\nLine 2 with, comma'));
    expect(
      decoded[1][4],
      contains('Downloads/UserFeedback/Media/repro.mp4'),
    );
  });

  test('writes UTF-8 CSV bytes to scoped storage Downloads', () async {
    final storage = _MockScopedStorageService();
    when(
      () => storage.saveCsvToDownloads(
        bytes: any(named: 'bytes'),
        fileName: any(named: 'fileName'),
      ),
    ).thenAnswer(
      (_) async => const ScopedSaveResult(
        uri: 'content://media/external/downloads/77',
        displayPath: 'Downloads/UserFeedback/Exports/test.csv',
      ),
    );

    final service = CsvExportService(scopedStorageService: storage);
    final result = await service.exportToDownloads([
      FeedbackEntry(
        deviceOwnerName: 'Owner',
        deviceOwnerEmail: 'owner@test.com',
        submitterName: 'User',
        submitterEmail: 'user@test.com',
        submitterContact: '1234567',
        bugTitle: 'Minor UI overlap',
        severity: BugSeverity.low,
        bugDescription: 'Button overlaps label on small screen.',
        userDevice: 'Pixel 7',
        createdAt: DateTime(2026, 12, 7),
      ),
    ]);

    expect(result.rowCount, 1);
    expect(result.fileName, endsWith('.csv'));
    expect(
      result.storageResult.displayPath,
      'Downloads/UserFeedback/Exports/test.csv',
    );

    final captured = verify(
      () => storage.saveCsvToDownloads(
        bytes: captureAny(named: 'bytes'),
        fileName: any(named: 'fileName'),
      ),
    ).captured;
    final bytes = captured.first as Uint8List;
    expect(utf8.decode(bytes), startsWith('Device Owner,User Details,Bug/Issue'));
  });
}
