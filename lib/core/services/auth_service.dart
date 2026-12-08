import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../features/auth/models/owner_account.dart';

class AuthException implements Exception {
  const AuthException(this.message, {this.isConfigurationIssue = false});

  final String message;
  final bool isConfigurationIssue;

  @override
  String toString() => message;
}

/// Integrates Google Sign-In with Firebase Authentication so only the
/// authenticated device owner can collect and export feedback.
class AuthService {
  AuthService({bool? isFirebaseReady})
      : _firebaseReadyOverride = isFirebaseReady;

  final bool? _firebaseReadyOverride;
  bool _googleSignInInitialized = false;
  OwnerAccount? _demoOwner;

  bool get isFirebaseConfigured =>
      _firebaseReadyOverride ?? Firebase.apps.isNotEmpty;

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInInitialized) return;
    await GoogleSignIn.instance.initialize();
    _googleSignInInitialized = true;
  }

  OwnerAccount? getCurrentOwner() {
    if (_demoOwner != null) {
      return _demoOwner;
    }
    if (!isFirebaseConfigured) {
      return null;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return null;
    }
    return OwnerAccount(
      uid: user.uid,
      displayName: user.displayName ?? 'Device Owner',
      email: user.email ?? '',
      photoUrl: user.photoURL,
    );
  }

  Future<OwnerAccount> signInWithGoogle() async {
    if (!isFirebaseConfigured) {
      throw const AuthException(
        'Firebase is not configured yet. Add google-services.json in android/app/ '
        'or run `flutterfire configure` to enable live Google Sign-In.',
        isConfigurationIssue: true,
      );
    }

    try {
      await _ensureGoogleSignInInitialized();
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email', 'profile'],
      );

      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthException(
          'Google Sign-In did not return an ID token. Check OAuth client configuration in Firebase Console.',
        );
      }

      String? accessToken;
      try {
        final authClient = await account.authorizationClient
            .authorizationForScopes(const ['email', 'profile']);
        accessToken = authClient?.accessToken;
      } catch (_) {
        // FirebaseAuth only requires idToken when accessToken is unavailable.
      }

      final credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: accessToken,
      );

      final userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCredential.user;
      if (user == null) {
        throw const AuthException('Firebase sign-in returned no user profile.');
      }

      return OwnerAccount(
        uid: user.uid,
        displayName: user.displayName ?? account.displayName ?? 'Device Owner',
        email: user.email ?? account.email,
        photoUrl: user.photoURL ?? account.photoUrl,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthException('Google Sign-In was cancelled.');
      }
      throw AuthException(
        e.description ?? 'Google Sign-In failed (${e.code.name}).',
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(
        e.message ?? 'Firebase authentication failed (${e.code}).',
      );
    }
  }

  /// Available only when Firebase configuration files are not yet added,
  /// allowing offline evaluation of the full feedback & export flow.
  OwnerAccount signInDemoOwner() {
    _demoOwner = const OwnerAccount(
      uid: 'demo-owner-local',
      displayName: 'Device Owner (Demo)',
      email: 'owner@remoteward.demo',
      isDemo: true,
    );
    return _demoOwner!;
  }

  Future<void> signOut() async {
    _demoOwner = null;
    if (isFirebaseConfigured) {
      try {
        if (_googleSignInInitialized) {
          await GoogleSignIn.instance.signOut();
        }
      } catch (_) {
        // Ensure Firebase sign-out still proceeds.
      }
      await FirebaseAuth.instance.signOut();
    }
  }
}
