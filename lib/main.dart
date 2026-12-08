import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/di/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  var isFirebaseReady = false;
  try {
    await Firebase.initializeApp();
    isFirebaseReady = Firebase.apps.isNotEmpty;
  } catch (e) {
    debugPrint('Firebase initialization skipped (missing native config): $e');
  }

  await setupServiceLocator(isFirebaseReady: isFirebaseReady);

  runApp(const UserFeedbackApp());
}
