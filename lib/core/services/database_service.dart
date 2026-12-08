import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../features/feedback/models/feedback_entry.dart';
import '../../features/feedback/models/media_attachment.dart';

/// Dedicated local SQLite service layer for persisting user details,
/// feedback entries, and media attachment references.
class DatabaseService {
  DatabaseService({
    DatabaseFactory? databaseFactoryOverride,
    String? customDatabasePath,
  })  : _databaseFactory = databaseFactoryOverride,
        _customDatabasePath = customDatabasePath;

  static const String _dbName = 'user_feedback_app.db';
  static const int _dbVersion = 1;

  static const String tableSubmitters = 'submitters';
  static const String tableFeedbackEntries = 'feedback_entries';
  static const String tableMediaAttachments = 'media_attachments';

  final DatabaseFactory? _databaseFactory;
  final String? _customDatabasePath;
  Database? _database;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final factory = _databaseFactory ?? databaseFactory;
    final String path;
    if (_customDatabasePath != null) {
      path = _customDatabasePath;
    } else {
      final dbDir = await factory.getDatabasesPath();
      path = p.join(dbDir, _dbName);
    }

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableSubmitters (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        contact TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableFeedbackEntries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        submitter_id INTEGER NOT NULL,
        device_owner_name TEXT NOT NULL,
        device_owner_email TEXT NOT NULL,
        bug_title TEXT NOT NULL,
        severity TEXT NOT NULL,
        bug_description TEXT NOT NULL,
        user_device TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (submitter_id) REFERENCES $tableSubmitters (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableMediaAttachments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        feedback_id INTEGER NOT NULL,
        media_type TEXT NOT NULL,
        file_name TEXT NOT NULL,
        local_path TEXT NOT NULL,
        scoped_storage_uri TEXT NOT NULL,
        display_path TEXT NOT NULL,
        mime_type TEXT NOT NULL,
        size_bytes INTEGER NOT NULL,
        FOREIGN KEY (feedback_id) REFERENCES $tableFeedbackEntries (id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_feedback_created_at ON $tableFeedbackEntries (created_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_media_feedback_id ON $tableMediaAttachments (feedback_id)',
    );
  }

  /// Inserts a complete feedback submission atomically inside a transaction.
  Future<FeedbackEntry> insertFeedback(FeedbackEntry entry) async {
    final db = await database;
    return db.transaction((txn) async {
      final submitterId = await txn.insert(tableSubmitters, {
        'name': entry.submitterName,
        'email': entry.submitterEmail,
        'contact': entry.submitterContact,
        'created_at': entry.createdAt.toIso8601String(),
      });

      final feedbackId = await txn.insert(tableFeedbackEntries, {
        'submitter_id': submitterId,
        'device_owner_name': entry.deviceOwnerName,
        'device_owner_email': entry.deviceOwnerEmail,
        'bug_title': entry.bugTitle,
        'severity': entry.severity.label,
        'bug_description': entry.bugDescription,
        'user_device': entry.userDevice,
        'created_at': entry.createdAt.toIso8601String(),
      });

      final savedAttachments = <MediaAttachment>[];
      for (final attachment in entry.attachments) {
        final attachmentId = await txn.insert(
          tableMediaAttachments,
          attachment.toMap(feedbackId),
        );
        savedAttachments.add(
          attachment.copyWith(id: attachmentId, feedbackId: feedbackId),
        );
      }

      return entry.copyWith(
        id: feedbackId,
        attachments: savedAttachments,
      );
    });
  }

  /// Fetches all feedback entries joined with submitter details and media attachments.
  Future<List<FeedbackEntry>> getAllFeedbackEntries() async {
    final db = await database;

    final rows = await db.rawQuery('''
      SELECT
        f.id,
        f.device_owner_name,
        f.device_owner_email,
        f.bug_title,
        f.severity,
        f.bug_description,
        f.user_device,
        f.created_at,
        s.name AS submitter_name,
        s.email AS submitter_email,
        s.contact AS submitter_contact
      FROM $tableFeedbackEntries f
      INNER JOIN $tableSubmitters s ON s.id = f.submitter_id
      ORDER BY f.created_at DESC, f.id DESC
    ''');

    if (rows.isEmpty) {
      return const [];
    }

    final mediaRows = await db.query(
      tableMediaAttachments,
      orderBy: 'id ASC',
    );
    final mediaByFeedback = <int, List<MediaAttachment>>{};
    for (final row in mediaRows) {
      final attachment = MediaAttachment.fromMap(row);
      final feedbackId = attachment.feedbackId;
      if (feedbackId != null) {
        mediaByFeedback.putIfAbsent(feedbackId, () => []).add(attachment);
      }
    }

    return rows.map((row) {
      final id = row['id'] as int;
      return FeedbackEntry(
        id: id,
        deviceOwnerName: row['device_owner_name'] as String? ?? '',
        deviceOwnerEmail: row['device_owner_email'] as String? ?? '',
        submitterName: row['submitter_name'] as String? ?? '',
        submitterEmail: row['submitter_email'] as String? ?? '',
        submitterContact: row['submitter_contact'] as String? ?? '',
        bugTitle: row['bug_title'] as String? ?? '',
        severity: BugSeverity.fromLabel(row['severity'] as String? ?? 'Medium'),
        bugDescription: row['bug_description'] as String? ?? '',
        userDevice: row['user_device'] as String? ?? 'Unknown Device',
        createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ??
            DateTime.now(),
        attachments: List.unmodifiable(mediaByFeedback[id] ?? const []),
      );
    }).toList();
  }

  /// Returns total number of stored feedback submissions.
  Future<int> getFeedbackCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM $tableFeedbackEntries',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Deletes a single feedback entry by [id] (cascades to media attachments).
  Future<void> deleteFeedback(int id) async {
    final db = await database;
    await db.delete(
      tableFeedbackEntries,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Closes the database connection cleanly.
  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}
