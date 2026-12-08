import 'package:equatable/equatable.dart';

enum MediaType {
  image,
  video;

  static MediaType fromString(String value) {
    return MediaType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MediaType.image,
    );
  }
}

/// Represents a screenshot, image, or video attached to a feedback report.
class MediaAttachment extends Equatable {
  const MediaAttachment({
    this.id,
    this.feedbackId,
    required this.type,
    required this.fileName,
    required this.localPath,
    this.scopedStorageUri = '',
    this.displayPath = '',
    required this.mimeType,
    this.sizeBytes = 0,
  });

  final int? id;
  final int? feedbackId;
  final MediaType type;
  final String fileName;
  final String localPath;
  final String scopedStorageUri;
  final String displayPath;
  final String mimeType;
  final int sizeBytes;

  bool get isSavedToScopedStorage =>
      scopedStorageUri.isNotEmpty || displayPath.isNotEmpty;

  String get exportLink =>
      displayPath.isNotEmpty ? '$displayPath ($scopedStorageUri)' : localPath;

  MediaAttachment copyWith({
    int? id,
    int? feedbackId,
    MediaType? type,
    String? fileName,
    String? localPath,
    String? scopedStorageUri,
    String? displayPath,
    String? mimeType,
    int? sizeBytes,
  }) {
    return MediaAttachment(
      id: id ?? this.id,
      feedbackId: feedbackId ?? this.feedbackId,
      type: type ?? this.type,
      fileName: fileName ?? this.fileName,
      localPath: localPath ?? this.localPath,
      scopedStorageUri: scopedStorageUri ?? this.scopedStorageUri,
      displayPath: displayPath ?? this.displayPath,
      mimeType: mimeType ?? this.mimeType,
      sizeBytes: sizeBytes ?? this.sizeBytes,
    );
  }

  Map<String, Object?> toMap(int parentFeedbackId) {
    return {
      if (id != null) 'id': id,
      'feedback_id': parentFeedbackId,
      'media_type': type.name,
      'file_name': fileName,
      'local_path': localPath,
      'scoped_storage_uri': scopedStorageUri,
      'display_path': displayPath,
      'mime_type': mimeType,
      'size_bytes': sizeBytes,
    };
  }

  factory MediaAttachment.fromMap(Map<String, Object?> map) {
    return MediaAttachment(
      id: map['id'] as int?,
      feedbackId: map['feedback_id'] as int?,
      type: MediaType.fromString(map['media_type'] as String? ?? 'image'),
      fileName: map['file_name'] as String? ?? 'attachment',
      localPath: map['local_path'] as String? ?? '',
      scopedStorageUri: map['scoped_storage_uri'] as String? ?? '',
      displayPath: map['display_path'] as String? ?? '',
      mimeType: map['mime_type'] as String? ?? 'application/octet-stream',
      sizeBytes: map['size_bytes'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        id,
        feedbackId,
        type,
        fileName,
        localPath,
        scopedStorageUri,
        displayPath,
        mimeType,
        sizeBytes,
      ];
}
