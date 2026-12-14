import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/task.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/task_management.dart';
import 'scratchpad_sketch.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onChanged,
    this.onTap,
    this.isFeatured = false,
    this.onEdit,
    this.onDelete,
    this.onScratchpadTap,
    this.onScratchpadDelete,
    this.onFocusTap,
    this.onVoiceNoteTap,
    this.showTaskStatus = false,
    this.showDeadlineStatus = false,
  });

  final Task task;
  final ValueChanged<bool?> onChanged;
  final VoidCallback? onTap;
  final bool isFeatured;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onScratchpadTap;
  final VoidCallback? onScratchpadDelete;
  final VoidCallback? onFocusTap;
  final VoidCallback? onVoiceNoteTap;
  final bool showTaskStatus;
  final bool showDeadlineStatus;

  String _formatDeadline(DateTime deadline) {
    final day = deadline.day.toString().padLeft(2, '0');
    final month = deadline.month.toString().padLeft(2, '0');
    final year = deadline.year;
    final hour = deadline.hour.toString().padLeft(2, '0');
    final minute = deadline.minute.toString().padLeft(2, '0');

    return '$day/$month/$year, $hour:$minute';
  }

  _PriorityStyle _priorityStyle(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.high:
        return const _PriorityStyle(
          'Urgent',
          AppColors.coralSoft,
          AppColors.coral,
        );
      case TaskPriority.medium:
        return const _PriorityStyle(
          'Medium',
          AppColors.amberSoft,
          Color(0xFF9B6A00),
        );
      case TaskPriority.normal:
        return const _PriorityStyle(
          'Normal',
          AppColors.primarySoft,
          AppColors.primary,
        );
    }
  }

  Future<void> _openReferenceUrl(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        !uri.hasAuthority ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty) {
      _showLinkError(messenger, 'Tautan tidak valid.');
      return;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        _showLinkError(messenger, 'Tautan tidak dapat dibuka.');
      }
    } on PlatformException catch (error) {
      _showLinkError(
        messenger,
        'Tautan tidak dapat dibuka: ${error.message ?? error.code}',
      );
    } on MissingPluginException {
      _showLinkError(messenger, 'Fitur membuka tautan tidak tersedia.');
    }
  }

  void _showLinkError(ScaffoldMessengerState? messenger, String message) {
    if (messenger == null || !messenger.mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final priority = _priorityStyle(TaskManagement.priorityFor(task));
    final deadlineIndicator = showDeadlineStatus
        ? TaskManagement.deadlineIndicator(task)
        : null;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: task.isCompleted ? 0.64 : 1,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: isFeatured ? AppColors.coralSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          border: Border.all(
            color: isFeatured
                ? AppColors.coral.withValues(alpha: 0.35)
                : AppColors.line,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: task.isCompleted,
              onChanged: onChanged,
              activeColor: AppColors.success,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(AppSpacing.smallRadius),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w700,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(task.course, style: AppTextStyles.caption),
                      if (showTaskStatus) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Icon(
                              task.isCompleted
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 14,
                              color: task.isCompleted
                                  ? AppColors.success
                                  : AppColors.mutedInk,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              task.isCompleted ? 'Selesai' : 'Belum selesai',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 15,
                            color: priority.foreground,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              _formatDeadline(task.deadline),
                              style: AppTextStyles.caption.copyWith(
                                color: priority.foreground,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          _PriorityPill(
                            label: priority.label,
                            color: priority.background,
                            textColor: priority.foreground,
                          ),
                        ],
                      ),
                      if (deadlineIndicator case final indicator?) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Icon(
                              indicator == 'Terlambat' ||
                                      indicator == 'Deadline hari ini'
                                  ? Icons.warning_amber_rounded
                                  : Icons.info_outline_rounded,
                              size: 14,
                              color:
                                  indicator == 'Terlambat' ||
                                      indicator == 'Deadline hari ini'
                                  ? AppColors.coral
                                  : AppColors.amber,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              indicator,
                              style: AppTextStyles.caption.copyWith(
                                color:
                                    indicator == 'Terlambat' ||
                                        indicator == 'Deadline hari ini'
                                    ? AppColors.coral
                                    : const Color(0xFF9B6A00),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (task.scratchpad case final scratchpad?
                          when scratchpad.hasContent) ...[
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft.withValues(
                              alpha: 0.55,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppSpacing.smallRadius,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Scratchpad',
                                style: AppTextStyles.overline.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                              if (scratchpad.idea.trim().isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  scratchpad.idea.trim(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.ink,
                                  ),
                                ),
                              ],
                              if (scratchpad.strokes.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: SizedBox(
                                    width: 112,
                                    height: 160,
                                    child: ScratchpadSketch(
                                      key: const ValueKey(
                                        'task-card-scratchpad-preview',
                                      ),
                                      strokes: scratchpad.strokes,
                                      strokeColors: scratchpad.strokeColors,
                                      strokeWidths: scratchpad.strokeWidths,
                                      width: double.infinity,
                                      height: double.infinity,
                                    ),
                                  ),
                                ),
                              ],
                              if (scratchpad.reference.trim().isNotEmpty ||
                                  scratchpad.referenceUrl.trim().isNotEmpty ||
                                  scratchpad.strokes.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Wrap(
                                  spacing: AppSpacing.md,
                                  children: [
                                    if (scratchpad.reference.trim().isNotEmpty)
                                      const _ScratchpadDetail(
                                        icon: Icons.notes_rounded,
                                        label: 'Referensi',
                                      ),
                                    if (scratchpad.referenceUrl
                                        .trim()
                                        .isNotEmpty)
                                      _ScratchpadDetail(
                                        icon: Icons.link_rounded,
                                        label: 'Tautan',
                                        onTap: () => _openReferenceUrl(
                                          context,
                                          scratchpad.referenceUrl,
                                        ),
                                      ),
                                    if (scratchpad.strokes.isNotEmpty)
                                      _ScratchpadDetail(
                                        icon: Icons.draw_outlined,
                                        label:
                                            '${scratchpad.strokes.length} sketsa',
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      if (onScratchpadTap != null ||
                          onScratchpadDelete != null ||
                          onFocusTap != null ||
                          onVoiceNoteTap != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          children: [
                            if (onScratchpadTap != null)
                              TextButton.icon(
                                onPressed: onScratchpadTap,
                                icon: const Icon(
                                  Icons.edit_note_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  task.scratchpad?.hasContent == true
                                      ? 'Edit Scratchpad'
                                      : 'Scratchpad',
                                ),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                  ),
                                ),
                              ),
                            if (onScratchpadDelete != null &&
                                task.scratchpad?.hasContent == true)
                              TextButton.icon(
                                onPressed: onScratchpadDelete,
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                ),
                                label: const Text('Hapus Scratchpad'),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.coral,
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                  ),
                                ),
                              ),
                            if (onFocusTap != null)
                              TextButton.icon(
                                onPressed: onFocusTap,
                                icon: const Icon(
                                  Icons.timer_outlined,
                                  size: 18,
                                ),
                                label: const Text('Focus'),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                  ),
                                ),
                              ),
                            if (onVoiceNoteTap != null)
                              TextButton.icon(
                                onPressed: onVoiceNoteTap,
                                icon: Icon(
                                  task.voiceNotePath == null
                                      ? Icons.mic_none_rounded
                                      : Icons.graphic_eq_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  task.voiceNotePath == null
                                      ? 'Voice Note'
                                      : 'Lihat Voice Note',
                                ),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: onEdit,
              tooltip: 'Edit tugas',
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              onPressed: onDelete,
              tooltip: 'Hapus tugas',
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScratchpadDetail extends StatelessWidget {
  const _ScratchpadDetail({
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.primary),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: AppColors.primary),
        ),
      ],
    );

    if (onTap == null) return content;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.smallRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: 2,
        ),
        child: content,
      ),
    );
  }
}

class _PriorityStyle {
  const _PriorityStyle(this.label, this.background, this.foreground);

  final String label;
  final Color background;
  final Color foreground;
}

class _PriorityPill extends StatelessWidget {
  const _PriorityPill({
    required this.label,
    required this.color,
    required this.textColor,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTextStyles.overline.copyWith(
          color: textColor,
          letterSpacing: 0,
        ),
      ),
    );
  }
}
