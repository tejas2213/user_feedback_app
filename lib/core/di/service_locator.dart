import 'package:get_it/get_it.dart';

import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/export/bloc/export_bloc.dart';
import '../../features/feedback/bloc/feedback_flow_bloc.dart';
import '../services/auth_service.dart';
import '../services/biometric_service.dart';
import '../services/csv_export_service.dart';
import '../services/database_service.dart';
import '../services/device_info_service.dart';
import '../services/scoped_storage_service.dart';

final GetIt sl = GetIt.instance;

/// Registers all core services and BLoC factories with GetIt.
Future<void> setupServiceLocator({bool isFirebaseReady = false}) async {
  if (sl.isRegistered<DatabaseService>()) {
    await sl.reset();
  }

  // Core services (lazy singletons)
  sl.registerLazySingleton<DatabaseService>(() => DatabaseService());
  sl.registerLazySingleton<ScopedStorageService>(() => ScopedStorageService());
  sl.registerLazySingleton<BiometricService>(() => BiometricService());
  sl.registerLazySingleton<DeviceInfoService>(() => DeviceInfoService());
  sl.registerLazySingleton<CsvExportService>(
    () => CsvExportService(scopedStorageService: sl<ScopedStorageService>()),
  );
  sl.registerLazySingleton<AuthService>(
    () => AuthService(isFirebaseReady: isFirebaseReady),
  );

  // BLoCs
  sl.registerFactory<AuthBloc>(
    () => AuthBloc(authService: sl<AuthService>()),
  );
  sl.registerFactory<FeedbackFlowBloc>(
    () => FeedbackFlowBloc(
      databaseService: sl<DatabaseService>(),
      scopedStorageService: sl<ScopedStorageService>(),
      deviceInfoService: sl<DeviceInfoService>(),
    ),
  );
  sl.registerFactory<ExportBloc>(
    () => ExportBloc(
      databaseService: sl<DatabaseService>(),
      biometricService: sl<BiometricService>(),
      csvExportService: sl<CsvExportService>(),
    ),
  );
}
