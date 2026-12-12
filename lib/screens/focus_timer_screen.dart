import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/focus_log.dart';
import '../models/task.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

class FocusTimerSession extends ChangeNotifier {
  FocusTimerSession(this.task)
    : remaining = _focusDuration,
      focusLogs = List.of(task.focusLogs);

  static const _focusDuration = Duration(minutes: 25);
  static const _breakDuration = Duration(minutes: 5);
  static const _longBreakDuration = Duration(minutes: 15);
  static const _pomodorosPerCycle = 4;

  final Task task;
  final List<FocusLog> focusLogs;
  Duration remaining;
  Timer? _timer;
  bool isFocusPeriod = true;
  bool isLongBreak = false;
  bool isRunning = false;
  int completedFocusSessions = 0;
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

      if (remaining <= Duration.zero) {
        if (isFocusPeriod) {
          _recordFocusLog(_elapsedFocusSeconds);
          _elapsedFocusSeconds = 0;
          completedFocusSessions++;
          isFocusPeriod = false;
          isLongBreak = completedFocusSessions % _pomodorosPerCycle == 0;
          remaining = isLongBreak ? _longBreakDuration : _breakDuration;
        } else {
          if (isLongBreak) completedFocusSessions = 0;
          isFocusPeriod = true;
          isLongBreak = false;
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
    isLongBreak = false;
    completedFocusSessions = 0;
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

  String _phaseTitle(FocusTimerSession session) {
    if (session.isFocusPeriod) return 'Waktu fokus';
    if (session.isLongBreak) return 'Istirahat panjang';
    return 'Waktu istirahat';
  }

  String _phaseDescription(FocusTimerSession session) {
    if (session.isFocusPeriod) return 'Satu sesi fokus berlangsung 25 menit.';
    if (session.isLongBreak) {
      return 'Siklus 4 Pomodoro selesai. Istirahat panjang selama 15 menit.';
    }
    return 'Istirahat sejenak selama 5 menit.';
  }

  String _startButtonLabel(FocusTimerSession session) {
    if (session.isRunning) return 'Jeda';
    if (session.isFocusPeriod) return 'Mulai fokus';
    return 'Mulai istirahat';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Task>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _minimize();
      },
      child: AnimatedBuilder(
        animation: _session,
        builder: (context, _) {
          final session = _session;
          final totalFocusSeconds = session.focusLogs.fold<int>(
            0,
            (sum, log) => sum + log.durationSeconds,
          );

          return Scaffold(
            backgroundColor: AppColors.canvas,
            appBar: AppBar(
              title: const Text('Focus Timer'),
              leading: IconButton(
                onPressed: _minimize,
                tooltip: 'Kembali',
                icon: const Icon(Icons.arrow_back_rounded),
              ),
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
                        session.isFocusPeriod
                            ? Icons.center_focus_strong_rounded
                            : Icons.coffee_rounded,
                        size: 34,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(_phaseTitle(session), style: AppTextStyles.title),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        session.isFocusPeriod
                            ? 'Pomodoro ${session.completedFocusSessions + 1} dari 4'
                            : '${session.completedFocusSessions} dari 4 Pomodoro selesai',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          4,
                          (index) => Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                            ),
                            child: Icon(
                              index < session.completedFocusSessions
                                  ? Icons.check_circle_rounded
                                  : Icons.circle_outlined,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        _formatDuration(session.remaining),
                        style: AppTextStyles.heading.copyWith(fontSize: 56),
                        semanticsLabel:
                            '${session.remaining.inMinutes} menit '
                            '${session.remaining.inSeconds % 60} detik',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        _phaseDescription(session),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: session.toggleTimer,
                          icon: Icon(
                            session.isRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(_startButtonLabel(session)),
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
                          'Tercatat ${_formatDuration(Duration(seconds: totalFocusSeconds))}'
                          ' dalam ${session.focusLogs.length} sesi fokus.',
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
        final session = widget.session;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (_showActions) ...[
              _actionButton(
                tooltip: 'Buka timer',
                icon: Icons.open_in_full_rounded,
                onPressed: widget.onOpen,
              ),
              const SizedBox(height: AppSpacing.sm),
              _actionButton(
                tooltip: session.isRunning ? 'Jeda timer' : 'Lanjutkan timer',
                icon: session.isRunning
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                onPressed: session.toggleTimer,
              ),
              const SizedBox(height: AppSpacing.sm),
              _actionButton(
                tooltip: 'Reset timer',
                icon: Icons.restart_alt_rounded,
                onPressed: session.reset,
              ),
              const SizedBox(height: AppSpacing.sm),
              _actionButton(
                tooltip: 'Selesaikan timer',
                icon: Icons.check_rounded,
                color: AppColors.success,
                onPressed: widget.onFinish,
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
                  setState(() => _showActions = !_showActions);
                },
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: Center(
                    child: Text(
                      _formatDuration(session.remaining),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                      semanticsLabel:
                          'Timer ${_formatDuration(session.remaining)}',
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
