import 'package:equatable/equatable.dart';

import '../models/owner_account.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthLoading extends AuthState {
  const AuthLoading({this.message = 'Signing in with Google...'});

  final String message;

  @override
  List<Object?> get props => [message];
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated({required this.owner});

  final OwnerAccount owner;

  @override
  List<Object?> get props => [owner];
}

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({
    required this.isFirebaseConfigured,
    this.errorMessage,
    this.isConfigurationError = false,
  });

  final bool isFirebaseConfigured;
  final String? errorMessage;
  final bool isConfigurationError;

  @override
  List<Object?> get props =>
      [isFirebaseConfigured, errorMessage, isConfigurationError];
}
