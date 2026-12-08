import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/database_service.dart';
import '../../../core/services/device_info_service.dart';
import '../../../core/services/scoped_storage_service.dart';
import '../models/feedback_entry.dart';
import '../models/media_attachment.dart';
import 'feedback_flow_event.dart';
import 'feedback_flow_state.dart';

class FeedbackFlowBloc extends Bloc<FeedbackFlowEvent, FeedbackFlowState> {
  FeedbackFlowBloc({
    required DatabaseService databaseService,
    required ScopedStorageService scopedStorageService,
    required DeviceInfoService deviceInfoService,
  })  : _databaseService = databaseService,
        _scopedStorageService = scopedStorageService,
        _deviceInfoService = deviceInfoService,
        super(const FeedbackFlowState()) {
    on<FeedbackUserDetailsUpdated>(_onUserDetailsUpdated);
    on<FeedbackBugDetailsUpdated>(_onBugDetailsUpdated);
    on<FeedbackMediaAdded>(_onMediaAdded);
    on<FeedbackMediaRemoved>(_onMediaRemoved);
    on<FeedbackSubmitted>(_onSubmitted);
    on<FeedbackFlowReset>(_onReset);
  }

  final DatabaseService _databaseService;
  final ScopedStorageService _scopedStorageService;
  final DeviceInfoService _deviceInfoService;

  void _onUserDetailsUpdated(
    FeedbackUserDetailsUpdated event,
    Emitter<FeedbackFlowState> emit,
  ) {
    emit(
      state.copyWith(
        submitterName: event.name.trim(),
        submitterEmail: event.email.trim(),
        submitterContact: event.contact.trim(),
        status: FeedbackSubmissionStatus.editing,
        clearError: true,
      ),
    );
  }

  void _onBugDetailsUpdated(
    FeedbackBugDetailsUpdated event,
    Emitter<FeedbackFlowState> emit,
  ) {
    emit(
      state.copyWith(
        bugTitle: event.bugTitle.trim(),
        severity: event.severity,
        bugDescription: event.bugDescription.trim(),
        status: FeedbackSubmissionStatus.editing,
        clearError: true,
      ),
    );
  }

  void _onMediaAdded(
    FeedbackMediaAdded event,
    Emitter<FeedbackFlowState> emit,
  ) {
    final existingPaths = state.attachments.map((e) => e.localPath).toSet();
    final uniqueNew = event.items
        .where((item) => !existingPaths.contains(item.localPath))
        .toList();
    if (uniqueNew.isEmpty) return;

    emit(
      state.copyWith(
        attachments: List.unmodifiable([...state.attachments, ...uniqueNew]),
        status: FeedbackSubmissionStatus.editing,
        clearError: true,
      ),
    );
  }

  void _onMediaRemoved(
    FeedbackMediaRemoved event,
    Emitter<FeedbackFlowState> emit,
  ) {
    if (event.index < 0 || event.index >= state.attachments.length) {
      return;
    }
    final updated = [...state.attachments]..removeAt(event.index);
    emit(
      state.copyWith(
        attachments: List.unmodifiable(updated),
        status: FeedbackSubmissionStatus.editing,
        clearError: true,
      ),
    );
  }

  Future<void> _onSubmitted(
    FeedbackSubmitted event,
    Emitter<FeedbackFlowState> emit,
  ) async {
    emit(
      state.copyWith(
        status: FeedbackSubmissionStatus.submitting,
        savingStage: 'Saving media to Downloads (Scoped Storage)...',
        clearError: true,
      ),
    );

    try {
      final savedAttachments = <MediaAttachment>[];
      for (var i = 0; i < state.attachments.length; i++) {
        final item = state.attachments[i];
        emit(
          state.copyWith(
            status: FeedbackSubmissionStatus.submitting,
            savingStage:
                'Archiving media ${i + 1} of ${state.attachments.length} to Downloads...',
          ),
        );
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final scopedName = '${timestamp}_${i + 1}_${item.fileName}';
        final storageResult = await _scopedStorageService.saveMediaToDownloads(
          sourcePath: item.localPath,
          fileName: scopedName,
          mimeType: item.mimeType,
        );
        savedAttachments.add(
          item.copyWith(
            fileName: scopedName,
            scopedStorageUri: storageResult.uri,
            displayPath: storageResult.displayPath,
          ),
        );
      }

      emit(
        state.copyWith(
          status: FeedbackSubmissionStatus.submitting,
          savingStage: 'Writing feedback record to local SQLite database...',
        ),
      );

      final userDevice = await _deviceInfoService.getDeviceSummary();
      final entry = FeedbackEntry(
        deviceOwnerName: event.owner.displayName,
        deviceOwnerEmail: event.owner.email,
        submitterName: state.submitterName,
        submitterEmail: state.submitterEmail,
        submitterContact: state.submitterContact,
        bugTitle: state.bugTitle,
        severity: state.severity,
        bugDescription: state.bugDescription,
        userDevice: userDevice,
        createdAt: DateTime.now(),
        attachments: savedAttachments,
      );

      final persisted = await _databaseService.insertFeedback(entry);

      emit(
        state.copyWith(
          attachments: savedAttachments,
          status: FeedbackSubmissionStatus.submitted,
          savingStage: 'Completed',
          submittedEntry: persisted,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: FeedbackSubmissionStatus.failure,
          savingStage: '',
          errorMessage: 'Failed to submit feedback: $e',
        ),
      );
    }
  }

  void _onReset(
    FeedbackFlowReset event,
    Emitter<FeedbackFlowState> emit,
  ) {
    emit(const FeedbackFlowState());
  }
}
