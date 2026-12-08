import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class BiometricAuthResult {
  const BiometricAuthResult({
    required this.authenticated,
    this.errorMessage,
  });

  final bool authenticated;
  final String? errorMessage;
}

/// Handles owner verification using biometric (fingerprint/face) or device
/// password/PIN/pattern authentication before exporting feedback data.
class BiometricService {
  BiometricService({LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  Future<bool> isAuthenticationAvailable() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      return supported || canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<BiometricAuthResult> authenticateOwner({
    String reason =
        'Verify your identity with fingerprint or device password to export feedback CSV.',
  }) async {
    try {
      final isSupported = await isAuthenticationAvailable();
      if (!isSupported) {
        return const BiometricAuthResult(
          authenticated: false,
          errorMessage:
              'Biometric or device screen-lock authentication is not configured on this device.',
        );
      }

      final success = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );

      if (success) {
        return const BiometricAuthResult(authenticated: true);
      }
      return const BiometricAuthResult(
        authenticated: false,
        errorMessage: 'Authentication was cancelled or did not match.',
      );
    } on LocalAuthException catch (e) {
      return BiometricAuthResult(
        authenticated: false,
        errorMessage: _mapLocalAuthException(e),
      );
    } on PlatformException catch (e) {
      return BiometricAuthResult(
        authenticated: false,
        errorMessage: e.message ?? 'Biometric authentication failed (${e.code}).',
      );
    } catch (e) {
      return BiometricAuthResult(
        authenticated: false,
        errorMessage: 'Authentication error: $e',
      );
    }
  }

  String _mapLocalAuthException(LocalAuthException e) {
    switch (e.code) {
      case LocalAuthExceptionCode.noBiometricsEnrolled:
      case LocalAuthExceptionCode.noCredentialsSet:
        return 'No fingerprint or device password is set up. Please configure a screen lock in device settings.';
      case LocalAuthExceptionCode.noBiometricHardware:
      case LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable:
        return 'Biometric hardware is unavailable on this device.';
      case LocalAuthExceptionCode.temporaryLockout:
      case LocalAuthExceptionCode.biometricLockout:
        return 'Too many failed attempts. Please unlock your device and try again.';
      case LocalAuthExceptionCode.userCanceled:
      case LocalAuthExceptionCode.systemCanceled:
      case LocalAuthExceptionCode.timeout:
        return 'Authentication was cancelled before completion.';
      default:
        return e.description ?? 'Authentication failed (${e.code.name}).';
    }
  }
}
