import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/smooth_page_route.dart';
import '../../auth/models/owner_account.dart';
import '../../export/bloc/export_bloc.dart';
import '../../export/bloc/export_event.dart';
import '../bloc/feedback_flow_bloc.dart';
import '../bloc/feedback_flow_event.dart';
import '../bloc/feedback_flow_state.dart';
import '../models/media_attachment.dart';
import '../widgets/animated_pressable.dart';
import '../widgets/flow_step_header.dart';
import 'thank_you_screen.dart';

/// Screen 4: Attaches screenshots, images, or videos and submits feedback
/// to Scoped Storage (Downloads) + local SQLite database.
class MediaCollectionScreen extends StatefulWidget {
  const MediaCollectionScreen({super.key, required this.owner});

  final OwnerAccount owner;

  @override
  State<MediaCollectionScreen> createState() => _MediaCollectionScreenState();
}

class _MediaCollectionScreenState extends State<MediaCollectionScreen> {
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickMultipleImages() async {
    try {
      final files = await _picker.pickMultiImage(imageQuality: 90);
      if (files.isEmpty || !mounted) return;
      final items = await Future.wait(
        files.map((f) => _toAttachment(f, MediaType.image)),
      );
      if (mounted) {
        context.read<FeedbackFlowBloc>().add(FeedbackMediaAdded(items));
      }
    } catch (e) {
      _showPickerError(e);
    }
  }

  Future<void> _captureImage() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );
      if (file == null || !mounted) return;
      final item = await _toAttachment(file, MediaType.image);
      if (mounted) {
        context.read<FeedbackFlowBloc>().add(FeedbackMediaAdded([item]));
      }
    } catch (e) {
      _showPickerError(e);
    }
  }

  Future<void> _pickVideo(ImageSource source) async {
    try {
      final file = await _picker.pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 3),
      );
      if (file == null || !mounted) return;
      final item = await _toAttachment(file, MediaType.video);
      if (mounted) {
        context.read<FeedbackFlowBloc>().add(FeedbackMediaAdded([item]));
      }
    } catch (e) {
      _showPickerError(e);
    }
  }

  Future<MediaAttachment> _toAttachment(XFile file, MediaType type) async {
    final size = await file.length();
    final ext = p.extension(file.path).toLowerCase();
    final mimeType = switch (type) {
      MediaType.image => ext == '.png' ? 'image/png' : 'image/jpeg',
      MediaType.video => ext == '.mov' ? 'video/quicktime' : 'video/mp4',
    };
    return MediaAttachment(
      type: type,
      fileName: p.basename(file.path),
      localPath: file.path,
      mimeType: mimeType,
      sizeBytes: size,
    );
  }

  void _showPickerError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Could not access media: $error'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FeedbackFlowBloc, FeedbackFlowState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == FeedbackSubmissionStatus.submitted &&
            state.submittedEntry != null) {
          context.read<ExportBloc>().add(const ExportStatsRequested());
          Navigator.of(context).pushReplacement(
            SmoothPageRoute(
              builder: (_) => ThankYouScreen(entry: state.submittedEntry!),
            ),
          );
        }
      },
      builder: (context, state) {
        final isSubmitting =
            state.status == FeedbackSubmissionStatus.submitting;

        return Scaffold(
          appBar: AppBar(
            leading: isSubmitting
                ? null
                : IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const FadeSlideIn(
                          child: FlowStepHeader(
                            currentStep: 3,
                            totalSteps: 3,
                            stepLabel: 'Media Collection',
                            title: 'Attach screenshots or videos',
                            subtitle:
                                'Add visual context so engineers can pinpoint the issue faster. Media is stored in Downloads via Scoped Storage.',
                          ),
                        ),
                        const SizedBox(height: 22),
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 60),
                          child: GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 2,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.9,
                            children: [
                              _MediaActionTile(
                                icon: Icons.photo_library_outlined,
                                title: 'Screenshots / Images',
                                subtitle: 'From gallery',
                                onTap: isSubmitting ? null : _pickMultipleImages,
                              ),
                              _MediaActionTile(
                                icon: Icons.camera_alt_outlined,
                                title: 'Take Photo',
                                subtitle: 'Use camera',
                                onTap: isSubmitting ? null : _captureImage,
                              ),
                              _MediaActionTile(
                                icon: Icons.video_library_outlined,
                                title: 'Choose Video',
                                subtitle: 'Screen recording',
                                onTap: isSubmitting
                                    ? null
                                    : () => _pickVideo(ImageSource.gallery),
                              ),
                              _MediaActionTile(
                                icon: Icons.videocam_outlined,
                                title: 'Record Video',
                                subtitle: 'Capture live',
                                onTap: isSubmitting
                                    ? null
                                    : () => _pickVideo(ImageSource.camera),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (state.status == FeedbackSubmissionStatus.failure &&
                            state.errorMessage != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.roseSoft,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppTheme.rose.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              state.errorMessage!,
                              style: const TextStyle(
                                color: AppTheme.inkPrimary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        Row(
                          children: [
                            Text(
                              'Attached Files (${state.attachments.length})',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceMuted,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'Downloads/UserFeedback/Media',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.inkSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 240),
                          child: state.attachments.isEmpty
                              ? Container(
                                  key: const ValueKey('empty'),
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
                                        Icons.perm_media_outlined,
                                        size: 32,
                                        color: AppTheme.inkMuted,
                                      ),
                                      SizedBox(height: 10),
                                      Text(
                                        'No media attached yet (optional)',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.inkPrimary,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'You can add screenshots/videos above or submit right away.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: AppTheme.inkSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.separated(
                                  key: const ValueKey('list'),
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: state.attachments.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final item = state.attachments[index];
                                    return _AttachmentCard(
                                      attachment: item,
                                      onRemove: isSubmitting
                                          ? null
                                          : () => context
                                              .read<FeedbackFlowBloc>()
                                              .add(FeedbackMediaRemoved(index)),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isSubmitting && state.savingStage.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            state.savingStage,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      AnimatedPressable(
                        enabled: !isSubmitting,
                        child: ElevatedButton(
                          onPressed: isSubmitting
                              ? null
                              : () => context.read<FeedbackFlowBloc>().add(
                                    FeedbackSubmitted(owner: widget.owner),
                                  ),
                          child: isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.3,
                                    color: Colors.white,
                                  ),
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.check_circle_outline_rounded,
                                        size: 20),
                                    SizedBox(width: 8),
                                    Text('Submit Feedback'),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MediaActionTile extends StatelessWidget {
  const _MediaActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 19, color: AppTheme.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.inkPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentCard extends StatelessWidget {
  const _AttachmentCard({
    required this.attachment,
    required this.onRemove,
  });

  final MediaAttachment attachment;
  final VoidCallback? onRemove;

  String _formatBytes(int bytes) {
    if (bytes <= 0) return 'Unknown size';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final isImage = attachment.type == MediaType.image;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Container(
              width: 54,
              height: 54,
              color: AppTheme.inkPrimary,
              child: isImage && File(attachment.localPath).existsSync()
                  ? Image.file(
                      File(attachment.localPath),
                      fit: BoxFit.cover,
                    )
                  : Icon(
                      isImage
                          ? Icons.image_outlined
                          : Icons.play_circle_fill_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attachment.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${isImage ? 'Image' : 'Video'} • ${_formatBytes(attachment.sizeBytes)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            tooltip: 'Remove attachment',
            icon: const Icon(
              Icons.close_rounded,
              size: 20,
              color: AppTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
