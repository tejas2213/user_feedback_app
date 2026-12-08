import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:user_feedback_app/core/services/database_service.dart';
import 'package:user_feedback_app/features/feedback/models/feedback_entry.dart';
import 'package:user_feedback_app/features/feedback/models/media_attachment.dart';

void main() {
  sqfliteFfiInit();

  late DatabaseService dbService;

  setUp(() {
    dbService = DatabaseService(
      databaseFactoryOverride: databaseFactoryFfi,
      customDatabasePath: inMemoryDatabasePath,
    );
  });

  tearDown(() async {
    await dbService.close();
  });

  test('inserts feedback with submitter and media attachments atomically',
      () async {
    final entry = FeedbackEntry(
      deviceOwnerName: 'Tejas Owner',
      deviceOwnerEmail: 'tejas@example.com',
      submitterName: 'Aarav Sharma',
      submitterEmail: 'aarav@tester.com',
      submitterContact: '+91 9876543210',
      bugTitle: 'Checkout freeze',
      severity: BugSeverity.high,
      bugDescription: 'App freezes for 5 seconds when tapping Pay.',
      userDevice: 'Google Pixel 8 (Android 14, SDK 34)',
      createdAt: DateTime(2026, 12, 7, 20, 30),
      attachments: const [
        MediaAttachment(
          type: MediaType.image,
          fileName: 'screen_1.png',
          localPath: '/tmp/screen_1.png',
          scopedStorageUri: 'content://media/external/downloads/101',
          displayPath: 'Downloads/UserFeedback/Media/screen_1.png',
          mimeType: 'image/png',
          sizeBytes: 42000,
        ),
      ],
    );

    final saved = await dbService.insertFeedback(entry);
    expect(saved.id, isNotNull);
    expect(saved.attachments.single.id, isNotNull);
    expect(saved.attachments.single.feedbackId, saved.id);

    final count = await dbService.getFeedbackCount();
    expect(count, 1);

    final all = await dbService.getAllFeedbackEntries();
    expect(all, hasLength(1));
    expect(all.first.submitterName, 'Aarav Sharma');
    expect(all.first.bugTitle, 'Checkout freeze');
    expect(all.first.severity, BugSeverity.high);
    expect(all.first.attachments, hasLength(1));
    expect(
      all.first.attachments.first.displayPath,
      'Downloads/UserFeedback/Media/screen_1.png',
    );

    await dbService.deleteFeedback(saved.id!);
    expect(await dbService.getFeedbackCount(), 0);
  });
}
