import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:user_feedback_app/core/services/auth_service.dart';
import 'package:user_feedback_app/core/services/biometric_service.dart';
import 'package:user_feedback_app/core/services/csv_export_service.dart';
import 'package:user_feedback_app/core/services/database_service.dart';
import 'package:user_feedback_app/core/services/device_info_service.dart';
import 'package:user_feedback_app/core/services/scoped_storage_service.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_bloc.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_event.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_state.dart';
import 'package:user_feedback_app/features/auth/models/owner_account.dart';
import 'package:user_feedback_app/features/export/bloc/export_bloc.dart';
import 'package:user_feedback_app/features/export/bloc/export_event.dart';
import 'package:user_feedback_app/features/export/bloc/export_state.dart';
import 'package:user_feedback_app/features/feedback/bloc/feedback_flow_bloc.dart';
import 'package:user_feedback_app/features/feedback/bloc/feedback_flow_event.dart';
import 'package:user_feedback_app/features/feedback/bloc/feedback_flow_state.dart';
import 'package:user_feedback_app/features/feedback/models/feedback_entry.dart';
import 'package:user_feedback_app/features/feedback/models/media_attachment.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockDatabaseService extends Mock implements DatabaseService {}

class _MockScopedStorageService extends Mock implements ScopedStorageService {}

class _MockDeviceInfoService extends Mock implements DeviceInfoService {}

class _MockBiometricService extends Mock implements BiometricService {}

class _MockCsvExportService extends Mock implements CsvExportService {}

void main() {
  const owner = OwnerAccount(
    uid: 'owner-1',
    displayName: 'Tejas',
    email: 'tejas@remoteward.com',
  );

  final sampleEntry = FeedbackEntry(
    id: 1,
    deviceOwnerName: owner.displayName,
    deviceOwnerEmail: owner.email,
    submitterName: 'Alex',
    submitterEmail: 'alex@test.com',
    submitterContact: '9876543210',
    bugTitle: 'Broken login',
    severity: BugSeverity.high,
    bugDescription: 'Cannot tap submit button after keyboard opens.',
    userDevice: 'Pixel 8 (Android 14)',
    createdAt: DateTime(2026, 12, 7),
  );

  setUpAll(() {
    registerFallbackValue(sampleEntry);
  });

  group('AuthBloc', () {
    late _MockAuthService authService;

    setUp(() {
      authService = _MockAuthService();
    });

    blocTest<AuthBloc, AuthState>(
      'emits AuthAuthenticated when Google Sign-In succeeds',
      build: () {
        when(() => authService.isFirebaseConfigured).thenReturn(true);
        when(() => authService.signInWithGoogle()).thenAnswer((_) async => owner);
        return AuthBloc(authService: authService);
      },
      act: (bloc) => bloc.add(const AuthGoogleSignInRequested()),
      expect: () => [
        const AuthLoading(message: 'Authenticating device owner...'),
        const AuthAuthenticated(owner: owner),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthUnauthenticated with error when Google Sign-In fails',
      build: () {
        when(() => authService.isFirebaseConfigured).thenReturn(true);
        when(() => authService.signInWithGoogle())
            .thenThrow(const AuthException('Google Sign-In was cancelled.'));
        return AuthBloc(authService: authService);
      },
      act: (bloc) => bloc.add(const AuthGoogleSignInRequested()),
      expect: () => [
        const AuthLoading(message: 'Authenticating device owner...'),
        const AuthUnauthenticated(
          isFirebaseConfigured: true,
          errorMessage: 'Google Sign-In was cancelled.',
        ),
      ],
    );
  });

  group('FeedbackFlowBloc', () {
    late _MockDatabaseService dbService;
    late _MockScopedStorageService storageService;
    late _MockDeviceInfoService deviceInfoService;

    setUp(() {
      dbService = _MockDatabaseService();
      storageService = _MockScopedStorageService();
      deviceInfoService = _MockDeviceInfoService();
    });

    blocTest<FeedbackFlowBloc, FeedbackFlowState>(
      'archives media to scoped storage and inserts feedback into SQLite',
      build: () {
        when(
          () => storageService.saveMediaToDownloads(
            sourcePath: any(named: 'sourcePath'),
            fileName: any(named: 'fileName'),
            mimeType: any(named: 'mimeType'),
          ),
        ).thenAnswer(
          (_) async => const ScopedSaveResult(
            uri: 'content://downloads/1',
            displayPath: 'Downloads/UserFeedback/Media/shot.png',
          ),
        );
        when(() => deviceInfoService.getDeviceSummary())
            .thenAnswer((_) async => 'Pixel 8 (Android 14)');
        when(() => dbService.insertFeedback(any()))
            .thenAnswer((invocation) async {
          final arg = invocation.positionalArguments.first as FeedbackEntry;
          return arg.copyWith(id: 42);
        });

        return FeedbackFlowBloc(
          databaseService: dbService,
          scopedStorageService: storageService,
          deviceInfoService: deviceInfoService,
        );
      },
      act: (bloc) {
        bloc
          ..add(
            const FeedbackUserDetailsUpdated(
              name: 'Alex',
              email: 'alex@test.com',
              contact: '9876543210',
            ),
          )
          ..add(
            const FeedbackBugDetailsUpdated(
              bugTitle: 'Broken login',
              severity: BugSeverity.high,
              bugDescription: 'Cannot tap submit button after keyboard opens.',
            ),
          )
          ..add(
            const FeedbackMediaAdded([
              MediaAttachment(
                type: MediaType.image,
                fileName: 'shot.png',
                localPath: '/tmp/shot.png',
                mimeType: 'image/png',
                sizeBytes: 1024,
              ),
            ]),
          )
          ..add(const FeedbackSubmitted(owner: owner));
      },
      verify: (bloc) {
        expect(bloc.state.status, FeedbackSubmissionStatus.submitted);
        expect(bloc.state.submittedEntry?.id, 42);
        expect(
          bloc.state.submittedEntry?.attachments.single.scopedStorageUri,
          'content://downloads/1',
        );
        verify(() => dbService.insertFeedback(any())).called(1);
      },
    );
  });

  group('ExportBloc', () {
    late _MockDatabaseService dbService;
    late _MockBiometricService biometricService;
    late _MockCsvExportService csvExportService;

    setUp(() {
      dbService = _MockDatabaseService();
      biometricService = _MockBiometricService();
      csvExportService = _MockCsvExportService();
    });

    blocTest<ExportBloc, ExportState>(
      'blocks CSV export if biometric authentication fails',
      build: () {
        when(() => dbService.getAllFeedbackEntries())
            .thenAnswer((_) async => [sampleEntry]);
        when(() => biometricService.authenticateOwner()).thenAnswer(
          (_) async => const BiometricAuthResult(
            authenticated: false,
            errorMessage: 'Fingerprint mismatch',
          ),
        );
        return ExportBloc(
          databaseService: dbService,
          biometricService: biometricService,
          csvExportService: csvExportService,
        );
      },
      act: (bloc) => bloc.add(const ExportToCsvRequested()),
      verify: (bloc) {
        expect(bloc.state.status, ExportStatus.failure);
        expect(bloc.state.errorMessage, 'Fingerprint mismatch');
        verifyNever(() => csvExportService.exportToDownloads(any()));
      },
    );

    blocTest<ExportBloc, ExportState>(
      'exports CSV to Downloads when biometric authentication succeeds',
      build: () {
        when(() => dbService.getAllFeedbackEntries())
            .thenAnswer((_) async => [sampleEntry]);
        when(() => biometricService.authenticateOwner()).thenAnswer(
          (_) async => const BiometricAuthResult(authenticated: true),
        );
        when(() => csvExportService.exportToDownloads(any())).thenAnswer(
          (_) async => const CsvExportResult(
            fileName: 'export.csv',
            rowCount: 1,
            storageResult: ScopedSaveResult(
              uri: 'content://downloads/99',
              displayPath: 'Downloads/UserFeedback/Exports/export.csv',
            ),
          ),
        );
        return ExportBloc(
          databaseService: dbService,
          biometricService: biometricService,
          csvExportService: csvExportService,
        );
      },
      act: (bloc) => bloc.add(const ExportToCsvRequested()),
      verify: (bloc) {
        expect(bloc.state.status, ExportStatus.success);
        expect(bloc.state.lastExport?.rowCount, 1);
        verify(() => csvExportService.exportToDownloads([sampleEntry]))
            .called(1);
      },
    );
  });
}
