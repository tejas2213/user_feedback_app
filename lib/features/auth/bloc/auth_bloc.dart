import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/auth_service.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthService authService})
      : _authService = authService,
        super(const AuthInitial()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthGoogleSignInRequested>(_onGoogleSignInRequested);
    on<AuthDemoSignInRequested>(_onDemoSignInRequested);
    on<AuthSignOutRequested>(_onSignOutRequested);
  }

  final AuthService _authService;

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    final existing = _authService.getCurrentOwner();
    if (existing != null) {
      emit(AuthAuthenticated(owner: existing));
    } else {
      emit(
        AuthUnauthenticated(
          isFirebaseConfigured: _authService.isFirebaseConfigured,
        ),
      );
    }
  }

  Future<void> _onGoogleSignInRequested(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Authenticating device owner...'));
    try {
      final owner = await _authService.signInWithGoogle();
      emit(AuthAuthenticated(owner: owner));
    } on AuthException catch (e) {
      emit(
        AuthUnauthenticated(
          isFirebaseConfigured: _authService.isFirebaseConfigured,
          errorMessage: e.message,
          isConfigurationError: e.isConfigurationIssue,
        ),
      );
    } catch (e) {
      emit(
        AuthUnauthenticated(
          isFirebaseConfigured: _authService.isFirebaseConfigured,
          errorMessage: 'Unexpected sign-in error: $e',
        ),
      );
    }
  }

  Future<void> _onDemoSignInRequested(
    AuthDemoSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (_authService.isFirebaseConfigured) {
      return;
    }
    emit(const AuthLoading(message: 'Entering owner preview session...'));
    final owner = _authService.signInDemoOwner();
    emit(AuthAuthenticated(owner: owner));
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading(message: 'Signing out...'));
    await _authService.signOut();
    emit(
      AuthUnauthenticated(
        isFirebaseConfigured: _authService.isFirebaseConfigured,
      ),
    );
  }
}
