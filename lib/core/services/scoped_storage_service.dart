import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ScopedSaveResult {
  const ScopedSaveResult({
    required this.uri,
    required this.displayPath,
  });

  final String uri;
  final String displayPath;
}

/// Persists media files (images/videos) and CSV exports into the device's
/// Downloads directory using Android MediaStore (Scoped Storage) on Android 10+
/// and graceful fallbacks on older Android versions or non-Android platforms.
class ScopedStorageService {
  ScopedStorageService({MethodChannel? channel})
      : _channel = channel ??
            const MethodChannel('com.example.user_feedback_app/scoped_storage');

  final MethodChannel _channel;

  Future<ScopedSaveResult> saveMediaToDownloads({
    required String sourcePath,
    required String fileName,
    required String mimeType,
  }) async {
    final sanitizedName = _sanitizeFileName(fileName);

    if (!kIsWeb && Platform.isAndroid) {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'saveToDownloads',
        {
          'sourcePath': sourcePath,
          'fileName': sanitizedName,
          'mimeType': mimeType,
          'subFolder': 'Media',
        },
      );
      if (result != null) {
        return ScopedSaveResult(
          uri: result['uri'] as String? ?? '',
          displayPath: result['displayPath'] as String? ?? '',
        );
      }
    }

    return _saveToFallbackDownloads(
      fileName: sanitizedName,
      subFolder: 'Media',
      sourcePath: sourcePath,
    );
  }

  Future<ScopedSaveResult> saveCsvToDownloads({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final sanitizedName = _sanitizeFileName(fileName);

    if (!kIsWeb && Platform.isAndroid) {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'saveToDownloads',
        {
          'bytes': bytes,
          'fileName': sanitizedName,
          'mimeType': 'text/csv',
          'subFolder': 'Exports',
        },
      );
      if (result != null) {
        return ScopedSaveResult(
          uri: result['uri'] as String? ?? '',
          displayPath: result['displayPath'] as String? ?? '',
        );
      }
    }

    return _saveToFallbackDownloads(
      fileName: sanitizedName,
      subFolder: 'Exports',
      bytes: bytes,
    );
  }

  Future<ScopedSaveResult> _saveToFallbackDownloads({
    required String fileName,
    required String subFolder,
    String? sourcePath,
    Uint8List? bytes,
  }) async {
    final baseDir =
        await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
    final targetDir = Directory(p.join(baseDir.path, 'UserFeedback', subFolder));
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final targetFile = File(p.join(targetDir.path, fileName));
    if (bytes != null) {
      await targetFile.writeAsBytes(bytes, flush: true);
    } else if (sourcePath != null) {
      await File(sourcePath).copy(targetFile.path);
    }

    return ScopedSaveResult(
      uri: targetFile.uri.toString(),
      displayPath: targetFile.path,
    );
  }

  String _sanitizeFileName(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^\w.\-]+'), '_');
    return cleaned.isEmpty ? 'file_${DateTime.now().millisecondsSinceEpoch}' : cleaned;
  }
}
