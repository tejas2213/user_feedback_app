import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/service_locator.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/bloc/auth_event.dart';
import 'features/auth/bloc/auth_state.dart';
import 'features/auth/screens/google_login_screen.dart';
import 'features/export/bloc/export_bloc.dart';
import 'features/feedback/bloc/feedback_flow_bloc.dart';
import 'features/feedback/bloc/feedback_flow_event.dart';
import 'features/feedback/screens/user_details_screen.dart';

class UserFeedbackApp extends StatelessWidget {
  const UserFeedbackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (_) => sl<AuthBloc>()..add(const AuthCheckRequested()),
        ),
        BlocProvider<FeedbackFlowBloc>(
          create: (_) => sl<FeedbackFlowBloc>(),
        ),
        BlocProvider<ExportBloc>(
          create: (_) => sl<ExportBloc>(),
        ),
      ],
      child: MaterialApp(
        title: 'PulseFeedback',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthUnauthenticated) {
          context.read<FeedbackFlowBloc>().add(const FeedbackFlowReset());
        }
      },
      builder: (context, state) {
        final Widget screen;
        if (state is AuthAuthenticated) {
          screen = UserDetailsScreen(
            key: ValueKey('user-details-${state.owner.uid}'),
            owner: state.owner,
          );
        } else {
          screen = const GoogleLoginScreen(
            key: ValueKey('google-login'),
          );
        }

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: screen,
        );
      },
    );
  }
}
