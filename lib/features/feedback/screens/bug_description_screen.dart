import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/smooth_page_route.dart';
import '../../auth/models/owner_account.dart';
import '../bloc/feedback_flow_bloc.dart';
import '../bloc/feedback_flow_event.dart';
import '../models/feedback_entry.dart';
import '../widgets/animated_pressable.dart';
import '../widgets/flow_step_header.dart';
import 'media_collection_screen.dart';

/// Screen 3: Captures the bug/issue title, severity, and detailed description.
class BugDescriptionScreen extends StatefulWidget {
  const BugDescriptionScreen({super.key, required this.owner});

  final OwnerAccount owner;

  @override
  State<BugDescriptionScreen> createState() => _BugDescriptionScreenState();
}

class _BugDescriptionScreenState extends State<BugDescriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late BugSeverity _severity;

  @override
  void initState() {
    super.initState();
    final draft = context.read<FeedbackFlowBloc>().state;
    _titleController = TextEditingController(text: draft.bugTitle);
    _descriptionController = TextEditingController(text: draft.bugDescription);
    _severity = draft.severity;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _saveDraftToBloc() {
    context.read<FeedbackFlowBloc>().add(
          FeedbackBugDetailsUpdated(
            bugTitle: _titleController.text,
            severity: _severity,
            bugDescription: _descriptionController.text,
          ),
        );
  }

  void _onContinue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _saveDraftToBloc();
    Navigator.of(context).push(
      SmoothPageRoute(
        builder: (_) => MediaCollectionScreen(owner: widget.owner),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _saveDraftToBloc();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              _saveDraftToBloc();
              Navigator.of(context).pop();
            },
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const FadeSlideIn(
                          child: FlowStepHeader(
                            currentStep: 2,
                            totalSteps: 3,
                            stepLabel: 'Bug Description',
                            title: 'What issue occurred?',
                            subtitle:
                                'Provide a clear summary, severity level, and detailed reproduction notes.',
                          ),
                        ),
                        const SizedBox(height: 24),
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 70),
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
                                const Text(
                                  'Severity Level',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.inkPrimary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: BugSeverity.values.map((item) {
                                    final selected = item == _severity;
                                    final dotColor = switch (item) {
                                      BugSeverity.low => AppTheme.inkMuted,
                                      BugSeverity.medium => AppTheme.primary,
                                      BugSeverity.high => AppTheme.amber,
                                      BugSeverity.critical => AppTheme.rose,
                                    };
                                    return AnimatedPressable(
                                      onTap: () =>
                                          setState(() => _severity = item),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 9,
                                        ),
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? AppTheme.inkPrimary
                                              : AppTheme.surfaceMuted,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: selected
                                                ? AppTheme.inkPrimary
                                                : AppTheme.border,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: BoxDecoration(
                                                color: dotColor,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 7),
                                            Text(
                                              item.label,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: selected
                                                    ? Colors.white
                                                    : AppTheme.inkPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'Bug / Issue Title',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.inkPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _titleController,
                                  textInputAction: TextInputAction.next,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: const InputDecoration(
                                    hintText:
                                        'e.g. Payment button freezes on checkout',
                                    prefixIcon: Icon(Icons.bug_report_outlined),
                                  ),
                                  validator: (value) {
                                    if ((value?.trim().length ?? 0) < 3) {
                                      return 'Enter a short summary of the bug or issue.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Detailed Description',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.inkPrimary,
                                      ),
                                    ),
                                    ValueListenableBuilder<TextEditingValue>(
                                      valueListenable: _descriptionController,
                                      builder: (_, value, _) => Text(
                                        '${value.text.trim().length} chars',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppTheme.inkMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _descriptionController,
                                  maxLines: 6,
                                  minLines: 5,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: const InputDecoration(
                                    alignLabelWithHint: true,
                                    hintText:
                                        'Describe steps to reproduce, expected outcome, and what actually happened...',
                                  ),
                                  validator: (value) {
                                    if ((value?.trim().length ?? 0) < 10) {
                                      return 'Please provide at least 10 characters of detail.';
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
                        Text('Continue to Media Collection'),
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
