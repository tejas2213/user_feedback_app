import 'package:equatable/equatable.dart';

import '../models/feedback_entry.dart';
import '../models/media_attachment.dart';

enum FeedbackSubmissionStatus {
  editing,
  submitting,
  submitted,
  failure,
}

class FeedbackFlowState extends Equatable {
  const FeedbackFlowState({
    this.submitterName = '',
    this.submitterEmail = '',
    this.submitterContact = '',
    this.bugTitle = '',
    this.severity = BugSeverity.medium,
    this.bugDescription = '',
    this.attachments = const [],
    this.status = FeedbackSubmissionStatus.editing,
    this.savingStage = '',
    this.submittedEntry,
    this.errorMessage,
  });

  final String submitterName;
  final String submitterEmail;
  final String submitterContact;
  final String bugTitle;
  final BugSeverity severity;
  final String bugDescription;
  final List<MediaAttachment> attachments;
  final FeedbackSubmissionStatus status;
  final String savingStage;
  final FeedbackEntry? submittedEntry;
  final String? errorMessage;

  FeedbackFlowState copyWith({
    String? submitterName,
    String? submitterEmail,
    String? submitterContact,
    String? bugTitle,
    BugSeverity? severity,
    String? bugDescription,
    List<MediaAttachment>? attachments,
    FeedbackSubmissionStatus? status,
    String? savingStage,
    FeedbackEntry? submittedEntry,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FeedbackFlowState(
      submitterName: submitterName ?? this.submitterName,
      submitterEmail: submitterEmail ?? this.submitterEmail,
      submitterContact: submitterContact ?? this.submitterContact,
      bugTitle: bugTitle ?? this.bugTitle,
      severity: severity ?? this.severity,
      bugDescription: bugDescription ?? this.bugDescription,
      attachments: attachments ?? this.attachments,
      status: status ?? this.status,
      savingStage: savingStage ?? this.savingStage,
      submittedEntry: submittedEntry ?? this.submittedEntry,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        submitterName,
        submitterEmail,
        submitterContact,
        bugTitle,
        severity,
        bugDescription,
        attachments,
        status,
        savingStage,
        submittedEntry,
        errorMessage,
      ];
}
