import 'dart:async';

import 'package:flutter/material.dart';

import '../models/focus_log.dart';
import '../models/task.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

class FocusTimerSession extends ChangeNotifier {
  FocusTimerSession(this.task)
    : remaining = const Duration(minutes: 25),
      focusLogs = List.of(task.focusLogs);

  static const _focusDuration = Duration(minutes: 25);
  static const _breakDuration = Duration(minutes: 5);

  final Task task;
  final List<FocusLog> focusLogs;
  Duration remaining;
  Timer? _timer;
  bool isFocusPeriod = true;
  bool isRunning = false;
  int _elapsedFocusSeconds = 0;

  void toggleTimer() {
    if (isRunning) {
      _timer?.cancel();
      isRunning = false;
      notifyListeners();
      return;
    }

    isRunning = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      remaining -= const Duration(seconds: 1);
      if (isFocusPeriod) _elapsedFocusSeconds++;

      if (remaining == Duration.zero) {
        if (isFocusPeriod) {
          _recordFocusLog(_elapsedFocusSeconds);
          _elapsedFocusSeconds = 0;
          isFocusPeriod = false;
          remaining = _breakDuration;
        } else {
          isFocusPeriod = true;
          remaining = _focusDuration;
        }
      }

      notifyListeners();
    });
    notifyListeners();
  }

  void reset() {
    _timer?.cancel();
    isRunning = false;
    isFocusPeriod = true;
    remaining = _focusDuration;
    _elapsedFocusSeconds = 0;
    notifyListeners();
  }

  Task finish() {
    _timer?.cancel();
    isRunning = false;
    _recordFocusLog(_elapsedFocusSeconds);
    _elapsedFocusSeconds = 0;
    notifyListeners();
    return task.copyWith(focusLogs: List.of(focusLogs));
  }

  void _recordFocusLog(int durationSeconds) {
    if (durationSeconds <= 0) return;
    focusLogs.add(
      FocusLog(durationSeconds: durationSeconds, date: DateTime.now()),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class FocusTimerScreen extends StatefulWidget {
  const FocusTimerScreen({super.key, required this.task, this.session});

  final Task task;
  final FocusTimerSession? session;

  @override
  State<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends State<FocusTimerScreen> {
  late final FocusTimerSession _session =
      widget.session ?? FocusTimerSession(widget.task);
  late final bool _ownsSession = widget.session == null;

  @override
  void dispose() {
    if (_ownsSession) _session.dispose();
    super.dispose();
  }

  void _close() {
    Navigator.pop(context, _session.finish());
  }

  void _minimize() {
    Navigator.pop<Task>(context);
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Task>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: AnimatedBuilder(
        animation: _session,
        builder: (context, _) {
          final totalFocusSeconds = _session.focusLogs.fold<int>(
            0,
            (sum, log) => sum + log.durationSeconds,
          );

          return Scaffold(
            backgroundColor: AppColors.canvas,
            appBar: AppBar(
              title: const Text('Focus Timer'),
              leading: IconButton(
                onPressed: _close,
                tooltip: 'Kembali',
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              actions: [
                if (_session.isRunning)
                  IconButton(
                    onPressed: _minimize,
                    tooltip: 'Minimalkan timer',
                    icon: const Icon(Icons.minimize_rounded),
                  ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.all(AppSpacing.page),
              children: [
                Text(widget.task.title, style: AppTextStyles.title),
                const SizedBox(height: AppSpacing.xs),
                Text(widget.task.course, style: AppTextStyles.caption),
                const SizedBox(height: AppSpacing.xxl),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _session.isFocusPeriod
                            ? Icons.center_focus_strong_rounded
                            : Icons.coffee_rounded,
                        size: 34,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        _session.isFocusPeriod
                            ? 'Waktu fokus'
                            : 'Waktu istirahat',
                        style: AppTextStyles.title,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        _formatDuration(_session.remaining),
                        style: AppTextStyles.heading.copyWith(fontSize: 56),
                        semanticsLabel:
                            '${_session.remaining.inMinutes} menit '
                            '${_session.remaining.inSeconds % 60} detik',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        _session.isFocusPeriod
                            ? 'Satu sesi fokus berlangsung 25 menit.'
                            : 'Istirahat sejenak selama 5 menit.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _session.toggleTimer,
                          icon: Icon(
                            _session.isRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(
                            _session.isRunning ? 'Jeda' : 'Mulai fokus',
                          ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton.icon(
                        onPressed: _close,
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Selesaikan dan simpan waktu'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(AppSpacing.smallRadius),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.timer_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Tercatat '
                          '${_formatDuration(Duration(seconds: totalFocusSeconds))}'
                          ' dalam ${_session.focusLogs.length} sesi fokus.',
                          style: AppTextStyles.body,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class MiniFocusTimer extends StatefulWidget {
  const MiniFocusTimer({
    super.key,
    required this.session,
    required this.onOpen,
    required this.onFinish,
  });

  final FocusTimerSession session;
  final VoidCallback onOpen;
  final VoidCallback onFinish;

  @override
  State<MiniFocusTimer> createState() => _MiniFocusTimerState();
}

class _MiniFocusTimerState extends State<MiniFocusTimer> {
  bool _showActions = false;

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Widget _actionButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
    Color color = AppColors.primary,
  }) {
    return Opacity(
      opacity: 0.75,
      child: Material(
        color: color,
        shape: const CircleBorder(),
        elevation: 3,
        child: SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            tooltip: tooltip,
            onPressed: onPressed,
            color: Colors.white,
            iconSize: 22,
            icon: Icon(icon),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.session,
      builder: (context, _) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_showActions) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _actionButton(
                    tooltip: widget.session.isRunning
                        ? 'Jeda timer'
                        : 'Lanjutkan timer',
                    icon: widget.session.isRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    onPressed: widget.session.toggleTimer,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _actionButton(
                    tooltip: 'Reset timer',
                    icon: Icons.restart_alt_rounded,
                    onPressed: widget.session.reset,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _actionButton(
                    tooltip: 'Selesaikan timer',
                    icon: Icons.check_rounded,
                    color: AppColors.success,
                    onPressed: widget.onFinish,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Material(
              color: AppColors.primary,
              shape: const CircleBorder(),
              elevation: 6,
              child: InkWell(
                key: const ValueKey('mini-focus-timer'),
                customBorder: const CircleBorder(),
                onTap: () {
                  if (_showActions) {
                    widget.onOpen();
                  } else {
                    setState(() => _showActions = true);
                  }
                },
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: Center(
                    child: Text(
                      _formatDuration(widget.session.remaining),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                      semanticsLabel:
                          'Timer ${_formatDuration(widget.session.remaining)}',
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
