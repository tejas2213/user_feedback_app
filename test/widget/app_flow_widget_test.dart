import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:user_feedback_app/app.dart';
import 'package:user_feedback_app/core/di/service_locator.dart';
import 'package:user_feedback_app/core/services/auth_service.dart';
import 'package:user_feedback_app/core/services/biometric_service.dart';
import 'package:user_feedback_app/core/services/csv_export_service.dart';
import 'package:user_feedback_app/core/services/database_service.dart';
import 'package:user_feedback_app/core/services/device_info_service.dart';
import 'package:user_feedback_app/core/services/scoped_storage_service.dart';
import 'package:user_feedback_app/features/auth/bloc/auth_bloc.dart';
import 'package:user_feedback_app/features/auth/models/owner_account.dart';
import 'package:user_feedback_app/features/export/bloc/export_bloc.dart';
import 'package:user_feedback_app/features/feedback/bloc/feedback_flow_bloc.dart';
import 'package:user_feedback_app/features/feedback/models/feedback_entry.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockDatabaseService extends Mock implements DatabaseService {}

class _MockScopedStorageService extends Mock implements ScopedStorageService {}

class _MockDeviceInfoService extends Mock implements DeviceInfoService {}

class _MockBiometricService extends Mock implements BiometricService {}

class _MockCsvExportService extends Mock implements CsvExportService {}

void main() {
  const owner = OwnerAccount(
    uid: 'owner-1',
    displayName: 'Tejas Owner',
    email: 'tejas@remoteward.com',
  );

  late _MockAuthService authService;
  late _MockDatabaseService dbService;
  late _MockScopedStorageService storageService;
  late _MockDeviceInfoService deviceInfoService;
  late _MockBiometricService biometricService;
  late _MockCsvExportService csvExportService;

  setUpAll(() {
    registerFallbackValue(
      FeedbackEntry(
        deviceOwnerName: 'Owner',
        deviceOwnerEmail: 'owner@test.com',
        submitterName: 'User',
        submitterEmail: 'user@test.com',
        submitterContact: '1234567890',
        bugTitle: 'Bug',
        severity: BugSeverity.low,
        bugDescription: 'Detailed bug description',
        userDevice: 'Test Device',
        createdAt: DateTime(2026),
      ),
    );
  });

  setUp(() async {
    await sl.reset();

    authService = _MockAuthService();
    dbService = _MockDatabaseService();
    storageService = _MockScopedStorageService();
    deviceInfoService = _MockDeviceInfoService();
    biometricService = _MockBiometricService();
    csvExportService = _MockCsvExportService();

    when(() => authService.isFirebaseConfigured).thenReturn(true);
    when(() => authService.getCurrentOwner()).thenReturn(null);
    when(() => authService.signInWithGoogle()).thenAnswer((_) async => owner);
    when(() => authService.signOut()).thenAnswer((_) async {});
    when(() => dbService.getAllFeedbackEntries()).thenAnswer((_) async => []);
    when(() => deviceInfoService.getDeviceSummary())
        .thenAnswer((_) async => 'Test Phone (Android 14)');
    when(() => dbService.insertFeedback(any()))
        .thenAnswer((invocation) async {
      final entry = invocation.positionalArguments.first as FeedbackEntry;
      return entry.copyWith(id: 101);
    });

    sl.registerFactory<AuthBloc>(() => AuthBloc(authService: authService));
    sl.registerFactory<FeedbackFlowBloc>(
      () => FeedbackFlowBloc(
        databaseService: dbService,
        scopedStorageService: storageService,
        deviceInfoService: deviceInfoService,
      ),
    );
    sl.registerFactory<ExportBloc>(
      () => ExportBloc(
        databaseService: dbService,
        biometricService: biometricService,
        csvExportService: csvExportService,
      ),
    );
  });

  tearDown(() async {
    await sl.reset();
  });

  testWidgets('navigates cleanly across all 5 screens and auto-redirects',
      (tester) async {
    await tester.pumpWidget(const UserFeedbackApp());
    await tester.pumpAndSettle();

    // Screen 1: Google Login Screen
    expect(find.text('Continue with Google'), findsOneWidget);
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    // Screen 2: User Details Screen
    expect(find.text('Who is submitting feedback?'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Aarav Tester');
    await tester.enterText(fields.at(1), 'aarav@example.com');
    await tester.enterText(fields.at(2), '+91 9876543210');

    await tester.tap(find.text('Continue to Bug Description'));
    await tester.pumpAndSettle();

    // Screen 3: Bug Description Screen
    expect(find.text('What issue occurred?'), findsOneWidget);
    final bugFields = find.byType(TextFormField);
    await tester.enterText(bugFields.at(0), 'Export sheet clipped');
    await tester.enterText(
      bugFields.at(1),
      'Bottom padding overlaps action button on compact displays.',
    );

    await tester.tap(find.text('Continue to Media Collection'));
    await tester.pumpAndSettle();

    // Screen 4: Media Collection Screen
    expect(find.text('Attach screenshots or videos'), findsOneWidget);
    await tester.tap(find.text('Submit Feedback'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    // Screen 5: Thank You Screen
    expect(find.text('Thank you!'), findsOneWidget);
    expect(find.text('#101'), findsOneWidget);

    // Wait for automatic redirect (4 seconds) back to User Details Screen
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text('Who is submitting feedback?'), findsOneWidget);
  });
}
