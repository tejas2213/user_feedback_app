import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/biometric_service.dart';
import '../../../core/services/csv_export_service.dart';
import '../../../core/services/database_service.dart';
import 'export_event.dart';
import 'export_state.dart';

class ExportBloc extends Bloc<ExportEvent, ExportState> {
  ExportBloc({
    required DatabaseService databaseService,
    required BiometricService biometricService,
    required CsvExportService csvExportService,
  })  : _databaseService = databaseService,
        _biometricService = biometricService,
        _csvExportService = csvExportService,
        super(const ExportState()) {
    on<ExportStatsRequested>(_onStatsRequested);
    on<ExportToCsvRequested>(_onExportToCsvRequested);
    on<ExportFeedbackDeleted>(_onFeedbackDeleted);
    on<ExportStatusCleared>(_onStatusCleared);
  }

  final DatabaseService _databaseService;
  final BiometricService _biometricService;
  final CsvExportService _csvExportService;

  Future<void> _onStatsRequested(
    ExportStatsRequested event,
    Emitter<ExportState> emit,
  ) async {
    emit(state.copyWith(status: ExportStatus.loadingStats, clearError: true));
    try {
      final entries = await _databaseService.getAllFeedbackEntries();
      emit(
        state.copyWith(
          status: ExportStatus.ready,
          feedbackCount: entries.length,
          entries: List.unmodifiable(entries),
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ExportStatus.failure,
          errorMessage: 'Unable to load stored feedback: $e',
        ),
      );
    }
  }

  Future<void> _onExportToCsvRequested(
    ExportToCsvRequested event,
    Emitter<ExportState> emit,
  ) async {
    try {
      final entries = await _databaseService.getAllFeedbackEntries();
      if (entries.isEmpty) {
        emit(
          state.copyWith(
            status: ExportStatus.failure,
            feedbackCount: 0,
            entries: const [],
            errorMessage: 'No feedback entries collected yet to export.',
          ),
        );
        return;
      }

      emit(
        state.copyWith(
          status: ExportStatus.authenticating,
          feedbackCount: entries.length,
          entries: List.unmodifiable(entries),
          clearError: true,
        ),
      );

      final authResult = await _biometricService.authenticateOwner();
      if (!authResult.authenticated) {
        emit(
          state.copyWith(
            status: ExportStatus.failure,
            errorMessage:
                authResult.errorMessage ?? 'Biometric verification required.',
          ),
        );
        return;
      }

      emit(
        state.copyWith(
          status: ExportStatus.exporting,
          clearError: true,
        ),
      );

      final exportResult = await _csvExportService.exportToDownloads(entries);

      emit(
        state.copyWith(
          status: ExportStatus.success,
          lastExport: exportResult,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ExportStatus.failure,
          errorMessage: 'CSV export failed: $e',
        ),
      );
    }
  }

  Future<void> _onFeedbackDeleted(
    ExportFeedbackDeleted event,
    Emitter<ExportState> emit,
  ) async {
    await _databaseService.deleteFeedback(event.feedbackId);
    add(const ExportStatsRequested());
  }

  void _onStatusCleared(
    ExportStatusCleared event,
    Emitter<ExportState> emit,
  ) {
    emit(state.copyWith(status: ExportStatus.ready, clearError: true));
  }
}
