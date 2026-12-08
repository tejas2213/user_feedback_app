import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/smooth_page_route.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../auth/models/owner_account.dart';
import '../../export/bloc/export_bloc.dart';
import '../../export/bloc/export_event.dart';
import '../../export/bloc/export_state.dart';
import '../../export/widgets/export_bottom_sheet.dart';
import '../bloc/feedback_flow_bloc.dart';
import '../bloc/feedback_flow_event.dart';
import '../bloc/feedback_flow_state.dart';
import '../widgets/animated_pressable.dart';
import '../widgets/flow_step_header.dart';
import 'bug_description_screen.dart';

/// Screen 2: Collects details of the user submitting feedback (name, email, contact).
/// Also surfaces the authenticated Device Owner header and Biometric CSV Export trigger.
class UserDetailsScreen extends StatefulWidget {
  const UserDetailsScreen({super.key, required this.owner});

  final OwnerAccount owner;

  @override
  State<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends State<UserDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _contactController;

  @override
  void initState() {
    super.initState();
    final draft = context.read<FeedbackFlowBloc>().state;
    _nameController = TextEditingController(text: draft.submitterName);
    _emailController = TextEditingController(text: draft.submitterEmail);
    _contactController = TextEditingController(text: draft.submitterContact);

    context.read<ExportBloc>().add(const ExportStatsRequested());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  void _syncControllers(FeedbackFlowState state) {
    if (_nameController.text != state.submitterName) {
      _nameController.text = state.submitterName;
    }
    if (_emailController.text != state.submitterEmail) {
      _emailController.text = state.submitterEmail;
    }
    if (_contactController.text != state.submitterContact) {
      _contactController.text = state.submitterContact;
    }
  }

  void _onContinue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    context.read<FeedbackFlowBloc>().add(
          FeedbackUserDetailsUpdated(
            name: _nameController.text,
            email: _emailController.text,
            contact: _contactController.text,
          ),
        );

    Navigator.of(context).push(
      SmoothPageRoute(
        builder: (_) => BugDescriptionScreen(owner: widget.owner),
      ),
    );
  }

  void _openExportSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ExportBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<FeedbackFlowBloc, FeedbackFlowState>(
      listenWhen: (prev, curr) =>
          prev.submitterName != curr.submitterName ||
          prev.submitterEmail != curr.submitterEmail ||
          prev.submitterContact != curr.submitterContact,
      listener: (_, state) => _syncControllers(state),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _OwnerTopBar(
                owner: widget.owner,
                onExportTap: _openExportSheet,
                onSignOutTap: () => context.read<AuthBloc>().add(
                      const AuthSignOutRequested(),
                    ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const FadeSlideIn(
                          child: FlowStepHeader(
                            currentStep: 1,
                            totalSteps: 3,
                            stepLabel: 'User Details',
                            title: 'Who is submitting feedback?',
                            subtitle:
                                'Enter the reporter’s contact information so your team can follow up on the issue.',
                          ),
                        ),
                        const SizedBox(height: 24),
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 80),
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppTheme.surface,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _FieldLabel(text: 'Full Name'),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _nameController,
                                  textInputAction: TextInputAction.next,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. Aarav Sharma',
                                    prefixIcon:
                                        Icon(Icons.person_outline_rounded),
                                  ),
                                  validator: (value) {
                                    final trimmed = value?.trim() ?? '';
                                    if (trimmed.length < 2) {
                                      return 'Please enter the user’s full name.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 18),
                                const _FieldLabel(text: 'Email Address'),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _emailController,
                                  textInputAction: TextInputAction.next,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. aarav@company.com',
                                    prefixIcon:
                                        Icon(Icons.alternate_email_rounded),
                                  ),
                                  validator: (value) {
                                    final trimmed = value?.trim() ?? '';
                                    final emailRegex = RegExp(
                                      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                    );
                                    if (!emailRegex.hasMatch(trimmed)) {
                                      return 'Enter a valid email address.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 18),
                                const _FieldLabel(text: 'Contact Number'),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _contactController,
                                  textInputAction: TextInputAction.done,
                                  keyboardType: TextInputType.phone,
                                  onFieldSubmitted: (_) => _onContinue(),
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. +91 98765 43210',
                                    prefixIcon: Icon(Icons.phone_outlined),
                                  ),
                                  validator: (value) {
                                    final trimmed = value?.trim() ?? '';
                                    final digits = trimmed.replaceAll(
                                      RegExp(r'\D'),
                                      '',
                                    );
                                    if (digits.length < 7) {
                                      return 'Enter a valid contact number (at least 7 digits).';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: AnimatedPressable(
                  child: ElevatedButton(
                    onPressed: _onContinue,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Continue to Bug Description'),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 19),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnerTopBar extends StatelessWidget {
  const _OwnerTopBar({
    required this.owner,
    required this.onExportTap,
    required this.onSignOutTap,
  });

  final OwnerAccount owner;
  final VoidCallback onExportTap;
  final VoidCallback onSignOutTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: AppTheme.primarySoft,
            backgroundImage:
                owner.photoUrl != null ? NetworkImage(owner.photoUrl!) : null,
            child: owner.photoUrl == null
                ? Text(
                    owner.initials,
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  owner.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                Text(
                  owner.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          BlocBuilder<ExportBloc, ExportState>(
            builder: (context, exportState) {
              return AnimatedPressable(
                onTap: onExportTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.download_rounded,
                        size: 16,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Export',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
                      if (exportState.feedbackCount > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${exportState.feedbackCount}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
          IconButton(
            onPressed: onSignOutTap,
            tooltip: 'Sign out',
            icon: const Icon(
              Icons.logout_rounded,
              size: 20,
              color: AppTheme.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppTheme.inkPrimary,
      ),
    );
  }
}
