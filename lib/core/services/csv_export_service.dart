import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';

import '../../features/feedback/models/feedback_entry.dart';
import 'scoped_storage_service.dart';

class CsvExportResult {
  const CsvExportResult({
    required this.fileName,
    required this.rowCount,
    required this.storageResult,
  });

  final String fileName;
  final int rowCount;
  final ScopedSaveResult storageResult;
}

/// Formats collected feedback entries into the required 5-column CSV format
/// and writes the file into Scoped Storage (Downloads).
class CsvExportService {
  CsvExportService({required ScopedStorageService scopedStorageService})
      : _scopedStorageService = scopedStorageService;

  final ScopedStorageService _scopedStorageService;

  static const List<String> headers = [
    'Device Owner',
    'User Details',
    'Bug/Issue',
    'User Device',
    'Description and Media Links',
  ];

  /// Builds RFC-4180 CSV content for the provided [entries].
  String buildCsvContent(List<FeedbackEntry> entries) {
    final rows = <List<dynamic>>[
      headers,
      for (final entry in entries)
        [
          entry.formattedDeviceOwner,
          entry.formattedUserDetails,
          entry.formattedBugIssue,
          entry.userDevice,
          entry.formattedDescriptionAndMedia,
        ],
    ];
    return csv.encode(rows);
  }

  Future<CsvExportResult> exportToDownloads(List<FeedbackEntry> entries) async {
    final csvString = buildCsvContent(entries);
    final bytes = Uint8List.fromList(utf8.encode(csvString));
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'user_feedback_export_$timestamp.csv';

    final storageResult = await _scopedStorageService.saveCsvToDownloads(
      bytes: bytes,
      fileName: fileName,
    );

    return CsvExportResult(
      fileName: fileName,
      rowCount: entries.length,
      storageResult: storageResult,
    );
  }
}
