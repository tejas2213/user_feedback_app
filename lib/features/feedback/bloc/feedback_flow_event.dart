import 'package:equatable/equatable.dart';

import '../../auth/models/owner_account.dart';
import '../models/feedback_entry.dart';
import '../models/media_attachment.dart';

sealed class FeedbackFlowEvent extends Equatable {
  const FeedbackFlowEvent();

  @override
  List<Object?> get props => [];
}

final class FeedbackUserDetailsUpdated extends FeedbackFlowEvent {
  const FeedbackUserDetailsUpdated({
    required this.name,
    required this.email,
    required this.contact,
  });

  final String name;
  final String email;
  final String contact;

  @override
  List<Object?> get props => [name, email, contact];
}

final class FeedbackBugDetailsUpdated extends FeedbackFlowEvent {
  const FeedbackBugDetailsUpdated({
    required this.bugTitle,
    required this.severity,
    required this.bugDescription,
  });

  final String bugTitle;
  final BugSeverity severity;
  final String bugDescription;

  @override
  List<Object?> get props => [bugTitle, severity, bugDescription];
}

final class FeedbackMediaAdded extends FeedbackFlowEvent {
  const FeedbackMediaAdded(this.items);

  final List<MediaAttachment> items;

  @override
  List<Object?> get props => [items];
}

final class FeedbackMediaRemoved extends FeedbackFlowEvent {
  const FeedbackMediaRemoved(this.index);

  final int index;

  @override
  List<Object?> get props => [index];
}

final class FeedbackSubmitted extends FeedbackFlowEvent {
  const FeedbackSubmitted({required this.owner});

  final OwnerAccount owner;

  @override
  List<Object?> get props => [owner];
}

final class FeedbackFlowReset extends FeedbackFlowEvent {
  const FeedbackFlowReset();
}
