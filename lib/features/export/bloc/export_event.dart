import 'package:equatable/equatable.dart';

sealed class ExportEvent extends Equatable {
  const ExportEvent();

  @override
  List<Object?> get props => [];
}

final class ExportStatsRequested extends ExportEvent {
  const ExportStatsRequested();
}

final class ExportToCsvRequested extends ExportEvent {
  const ExportToCsvRequested();
}

final class ExportFeedbackDeleted extends ExportEvent {
  const ExportFeedbackDeleted(this.feedbackId);

  final int feedbackId;

  @override
  List<Object?> get props => [feedbackId];
}

final class ExportStatusCleared extends ExportEvent {
  const ExportStatusCleared();
}
