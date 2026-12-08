import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../bloc/feedback_flow_bloc.dart';
import '../bloc/feedback_flow_event.dart';
import '../models/feedback_entry.dart';
import '../widgets/animated_pressable.dart';

/// Screen 5: Displays an animated thank-you confirmation and automatically
/// redirects back to the User Details Screen to accept another entry.
class ThankYouScreen extends StatefulWidget {
  const ThankYouScreen({
    super.key,
    required this.entry,
    this.redirectDuration = const Duration(seconds: 4),
  });

  final FeedbackEntry entry;
  final Duration redirectDuration;

  @override
  State<ThankYouScreen> createState() => _ThankYouScreenState();
}

class _ThankYouScreenState extends State<ThankYouScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _countdownController;
  Timer? _redirectTimer;
  bool _hasRedirected = false;

  @override
  void initState() {
    super.initState();
    _countdownController = AnimationController(
      vsync: this,
      duration: widget.redirectDuration,
    )..forward();

    _redirectTimer = Timer(widget.redirectDuration, _redirectToUserDetails);
  }

  @override
  void dispose() {
    _redirectTimer?.cancel();
    _countdownController.dispose();
    super.dispose();
  }

  void _redirectToUserDetails() {
    if (_hasRedirected || !mounted) return;
    _hasRedirected = true;
    _redirectTimer?.cancel();
    context.read<FeedbackFlowBloc>().add(const FeedbackFlowReset());
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _redirectToUserDetails();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                FadeSlideIn(
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.4, end: 1.0),
                      duration: const Duration(milliseconds: 520),
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) {
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: AppTheme.emeraldSoft,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTheme.emerald.withValues(alpha: 0.35),
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: AppTheme.emerald,
                          size: 48,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 80),
                  child: Column(
                    children: [
                      Text(
                        'Thank you!',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your feedback has been securely saved to the local database and media archived in Downloads.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 140),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      children: [
                        _SummaryRow(
                          label: 'Report ID',
                          value: '#${widget.entry.id ?? 'NEW'}',
                        ),
                        const Divider(height: 20, color: AppTheme.border),
                        _SummaryRow(
                          label: 'Submitted By',
                          value: widget.entry.submitterName,
                        ),
                        const Divider(height: 20, color: AppTheme.border),
                        _SummaryRow(
                          label: 'Issue',
                          value: widget.entry.formattedBugIssue,
                        ),
                        const Divider(height: 20, color: AppTheme.border),
                        _SummaryRow(
                          label: 'Media Saved',
                          value:
                              '${widget.entry.attachments.length} file(s) in Downloads',
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                AnimatedBuilder(
                  animation: _countdownController,
                  builder: (context, _) {
                    final remainingSeconds =
                        ((1 - _countdownController.value) *
                                widget.redirectDuration.inSeconds)
                            .ceil()
                            .clamp(0, widget.redirectDuration.inSeconds);
                    return Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: _countdownController.value,
                            minHeight: 6,
                            backgroundColor: AppTheme.border,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppTheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Returning to User Details in ${remainingSeconds}s...',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.inkSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                AnimatedPressable(
                  child: OutlinedButton(
                    onPressed: _redirectToUserDetails,
                    child: const Text('Submit Another Entry Now'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.inkSecondary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.inkPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
