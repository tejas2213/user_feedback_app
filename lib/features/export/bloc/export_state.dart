import 'package:equatable/equatable.dart';

import '../../../core/services/csv_export_service.dart';
import '../../feedback/models/feedback_entry.dart';

enum ExportStatus {
  initial,
  loadingStats,
  ready,
  authenticating,
  exporting,
  success,
  failure,
}

class ExportState extends Equatable {
  const ExportState({
    this.status = ExportStatus.initial,
    this.feedbackCount = 0,
    this.entries = const [],
    this.lastExport,
    this.errorMessage,
  });

  final ExportStatus status;
  final int feedbackCount;
  final List<FeedbackEntry> entries;
  final CsvExportResult? lastExport;
  final String? errorMessage;

  ExportState copyWith({
    ExportStatus? status,
    int? feedbackCount,
    List<FeedbackEntry>? entries,
    CsvExportResult? lastExport,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ExportState(
      status: status ?? this.status,
      feedbackCount: feedbackCount ?? this.feedbackCount,
      entries: entries ?? this.entries,
      lastExport: lastExport ?? this.lastExport,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        feedbackCount,
        entries,
        lastExport,
        errorMessage,
      ];
}
