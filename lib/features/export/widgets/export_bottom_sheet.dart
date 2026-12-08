import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../feedback/models/feedback_entry.dart';
import '../../feedback/widgets/animated_pressable.dart';
import '../bloc/export_bloc.dart';
import '../bloc/export_event.dart';
import '../bloc/export_state.dart';

/// Modal bottom sheet allowing the authenticated device owner to inspect
/// collected feedback and export it to CSV behind biometric/password auth.
class ExportBottomSheet extends StatefulWidget {
  const ExportBottomSheet({super.key});

  @override
  State<ExportBottomSheet> createState() => _ExportBottomSheetState();
}

class _ExportBottomSheetState extends State<ExportBottomSheet> {
  @override
  void initState() {
    super.initState();
    context.read<ExportBloc>().add(const ExportStatsRequested());
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomPadding),
        child: BlocBuilder<ExportBloc, ExportState>(
          builder: (context, state) {
            final isBusy = state.status == ExportStatus.authenticating ||
                state.status == ExportStatus.exporting;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppTheme.primarySoft,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.file_download_outlined,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Export Collected Feedback',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${state.feedbackCount} ${state.feedbackCount == 1 ? 'entry' : 'entries'} stored in local SQLite',
                            style: const TextStyle(
                              color: AppTheme.inkSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.fingerprint_rounded,
                        size: 20,
                        color: AppTheme.primary,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Biometric (fingerprint/password) verification is required before saving CSV to Downloads.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.inkSecondary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  child: Column(
                    children: [
                      if (state.status == ExportStatus.success &&
                          state.lastExport != null)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.emeraldSoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppTheme.emerald.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppTheme.emerald,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Exported ${state.lastExport!.rowCount} record(s)',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      color: AppTheme.inkPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Saved to: ${state.lastExport!.storageResult.displayPath}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (state.status == ExportStatus.failure &&
                          state.errorMessage != null)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.roseSoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppTheme.rose.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.lock_outline_rounded,
                                color: AppTheme.rose,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  state.errorMessage!,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.inkPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (state.status == ExportStatus.loadingStats)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state.entries.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 36,
                          color: AppTheme.inkMuted,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'No feedback collected yet',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.inkPrimary,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Complete a submission flow to populate the CSV export.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: state.entries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final entry = state.entries[index];
                        return _FeedbackSummaryTile(
                          entry: entry,
                          onDelete: isBusy || entry.id == null
                              ? null
                              : () => context.read<ExportBloc>().add(
                                    ExportFeedbackDeleted(entry.id!),
                                  ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 16),
                AnimatedPressable(
                  enabled: !isBusy && state.entries.isNotEmpty,
                  child: ElevatedButton.icon(
                    onPressed: isBusy || state.entries.isEmpty
                        ? null
                        : () => context
                            .read<ExportBloc>()
                            .add(const ExportToCsvRequested()),
                    icon: isBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.verified_user_rounded, size: 19),
                    label: Text(
                      switch (state.status) {
                        ExportStatus.authenticating =>
                          'Verifying Biometrics...',
                        ExportStatus.exporting => 'Writing CSV to Downloads...',
                        _ => 'Authenticate & Export CSV',
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FeedbackSummaryTile extends StatelessWidget {
  const _FeedbackSummaryTile({
    required this.entry,
    required this.onDelete,
  });

  final FeedbackEntry entry;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateFormat('MMM d, h:mm a').format(entry.createdAt);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _SeverityBadge(severity: entry.severity),
                    const SizedBox(width: 8),
                    Text(
                      formattedDate,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  entry.bugTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${entry.submitterName} • ${entry.attachments.length} media file(s)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              onPressed: onDelete,
              tooltip: 'Remove entry',
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 19,
                color: AppTheme.inkMuted,
              ),
            ),
        ],
      ),
    );
  }
}

class _SeverityBadge extends StatelessWidget {
  const _SeverityBadge({required this.severity});

  final BugSeverity severity;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (severity) {
      BugSeverity.low => (AppTheme.surfaceMuted, AppTheme.inkSecondary),
      BugSeverity.medium => (AppTheme.primarySoft, AppTheme.primary),
      BugSeverity.high => (AppTheme.amberSoft, AppTheme.amber),
      BugSeverity.critical => (AppTheme.roseSoft, AppTheme.rose),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        severity.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
