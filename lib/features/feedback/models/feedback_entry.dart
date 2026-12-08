import 'package:equatable/equatable.dart';

import 'media_attachment.dart';

enum BugSeverity {
  low('Low'),
  medium('Medium'),
  high('High'),
  critical('Critical');

  const BugSeverity(this.label);
  final String label;

  static BugSeverity fromLabel(String value) {
    return BugSeverity.values.firstWhere(
      (s) => s.label.toLowerCase() == value.toLowerCase(),
      orElse: () => BugSeverity.medium,
    );
  }
}

/// Complete user feedback record persisted in the local SQL database.
class FeedbackEntry extends Equatable {
  const FeedbackEntry({
    this.id,
    required this.deviceOwnerName,
    required this.deviceOwnerEmail,
    required this.submitterName,
    required this.submitterEmail,
    required this.submitterContact,
    required this.bugTitle,
    required this.severity,
    required this.bugDescription,
    required this.userDevice,
    required this.createdAt,
    this.attachments = const [],
  });

  final int? id;
  final String deviceOwnerName;
  final String deviceOwnerEmail;
  final String submitterName;
  final String submitterEmail;
  final String submitterContact;
  final String bugTitle;
  final BugSeverity severity;
  final String bugDescription;
  final String userDevice;
  final DateTime createdAt;
  final List<MediaAttachment> attachments;

  String get formattedDeviceOwner {
    final trimmed = deviceOwnerName.trim();
    if (trimmed.isEmpty) return deviceOwnerEmail;
    return '$trimmed ($deviceOwnerEmail)';
  }

  String get formattedUserDetails =>
      '$submitterName | $submitterEmail | $submitterContact';

  String get formattedBugIssue => '[${severity.label}] $bugTitle';

  String get formattedDescriptionAndMedia {
    if (attachments.isEmpty) {
      return bugDescription;
    }
    final links = attachments.map((a) => '- ${a.fileName}: ${a.exportLink}').join('\n');
    return '$bugDescription\n\nMedia Links:\n$links';
  }

  FeedbackEntry copyWith({
    int? id,
    String? deviceOwnerName,
    String? deviceOwnerEmail,
    String? submitterName,
    String? submitterEmail,
    String? submitterContact,
    String? bugTitle,
    BugSeverity? severity,
    String? bugDescription,
    String? userDevice,
    DateTime? createdAt,
    List<MediaAttachment>? attachments,
  }) {
    return FeedbackEntry(
      id: id ?? this.id,
      deviceOwnerName: deviceOwnerName ?? this.deviceOwnerName,
      deviceOwnerEmail: deviceOwnerEmail ?? this.deviceOwnerEmail,
      submitterName: submitterName ?? this.submitterName,
      submitterEmail: submitterEmail ?? this.submitterEmail,
      submitterContact: submitterContact ?? this.submitterContact,
      bugTitle: bugTitle ?? this.bugTitle,
      severity: severity ?? this.severity,
      bugDescription: bugDescription ?? this.bugDescription,
      userDevice: userDevice ?? this.userDevice,
      createdAt: createdAt ?? this.createdAt,
      attachments: attachments ?? this.attachments,
    );
  }

  @override
  List<Object?> get props => [
        id,
        deviceOwnerName,
        deviceOwnerEmail,
        submitterName,
        submitterEmail,
        submitterContact,
        bugTitle,
        severity,
        bugDescription,
        userDevice,
        createdAt,
        attachments,
      ];
}
