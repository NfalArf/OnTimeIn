import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';

import '../models/task.dart';
import '../services/task_voice_note_service.dart';
import '../theme/app_colors.dart';

typedef VoiceNoteTaskUpdater = Future<void> Function(
  Task updatedTask,
  Task previousTask,
);

class VoiceNoteScreen extends StatefulWidget {
  const VoiceNoteScreen({
    super.key,
    required this.task,
    required this.tasks,
    required this.onTaskUpdated,
  });

  final Task task;
  final List<Task> tasks;
  final VoiceNoteTaskUpdater onTaskUpdated;

  @override
  State<VoiceNoteScreen> createState() => _VoiceNoteScreenState();
}

class _VoiceNoteScreenState extends State<VoiceNoteScreen> {
  static const _background = AppColors.canvas;
  static const _card = AppColors.surface;
  static const _accent = AppColors.primary;

  late final List<Task> _tasks = List<Task>.of(widget.tasks);
  final AudioRecorder _recorder = AudioRecorder();
  final TextEditingController _searchController = TextEditingController();
  final Stopwatch _recordingStopwatch = Stopwatch();
  Timer? _recordingTimer;
  String _searchQuery = '';
  String? _recordingPath;
  int? _recordingTaskId;
  int _recordingSeconds = 0;
  int _selectedFilter = 0;
  bool _isRecording = false;

  Task get _targetTask => _tasks.firstWhere(
    (task) => task.id == widget.task.id,
    orElse: () => widget.task,
  );

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    if (_isRecording) unawaited(_recorder.stop());
    unawaited(_recorder.dispose());
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() => _searchQuery = _searchController.text.trim().toLowerCase());
  }

  List<Task> get _visibleNotes {
    return _tasks.where((task) {
      if (task.voiceNotePath == null) return false;
      if (_selectedFilter == 1 && task.id != widget.task.id) return false;
      if (_selectedFilter == 2 && task.id == widget.task.id) return false;
      if (_searchQuery.isEmpty) return true;
      return task.title.toLowerCase().contains(_searchQuery) ||
          task.course.toLowerCase().contains(_searchQuery);
    }).toList();
  }

  String _formatDuration(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainder';
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirmReplacement() async {
    if (_targetTask.voiceNotePath == null) return true;
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Rekam ulang voice note?'),
            content: const Text(
              'Rekaman baru akan menggantikan voice note tugas ini.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Lanjutkan'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _startRecording() async {
    if (_isRecording) return;
    if (kIsWeb) {
      _showMessage('Perekaman voice note tersedia di aplikasi Android.');
      return;
    }
    if (!await _confirmReplacement()) return;

    String? path;
    try {
      if (!await _recorder.hasPermission()) {
        _showMessage('Izin mikrofon diperlukan untuk merekam voice note.');
        return;
      }

      path = await TaskVoiceNoteService.createRecordingPath(_targetTask.id);
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      if (!mounted) {
        await _recorder.stop();
        await TaskVoiceNoteService.deleteRecording(path);
        return;
      }

      _recordingPath = path;
      _recordingTaskId = _targetTask.id;
      _recordingStopwatch
        ..reset()
        ..start();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(
          () => _recordingSeconds = _recordingStopwatch.elapsed.inSeconds,
        );
      });
      setState(() {
        _isRecording = true;
        _recordingSeconds = 0;
      });
    } on Exception catch (error) {
      if (path != null) {
        try {
          await TaskVoiceNoteService.deleteRecording(path);
        } on Exception catch (cleanupError) {
          _showMessage(
            'Gagal memulai rekaman dan file sementara tidak dapat dibersihkan: '
            '$cleanupError',
          );
          return;
        }
      }
      _showMessage('Gagal memulai rekaman voice note: $error');
    }
  }

  Future<bool> _stopRecording() async {
    if (!_isRecording) return true;
    final path = _recordingPath;
    final taskId = _recordingTaskId;
    if (path == null || taskId == null) {
      _showMessage('Data rekaman tidak lengkap.');
      return false;
    }

    String? savedPath;
    try {
      savedPath = await _recorder.stop();
    } on Exception catch (error) {
      _showMessage('Gagal menghentikan rekaman voice note: $error');
      return false;
    }

    _recordingStopwatch.stop();
    _recordingTimer?.cancel();
    _recordingTimer = null;
    final duration = _recordingStopwatch.elapsed.inSeconds;
    final savedRecordingPath = savedPath ?? path;
    if (mounted) {
      setState(() {
        _isRecording = false;
        _recordingPath = null;
        _recordingTaskId = null;
        _recordingSeconds = duration;
      });
    }

    final taskIndex = _tasks.indexWhere((task) => task.id == taskId);
    if (taskIndex == -1) {
      await TaskVoiceNoteService.deleteRecording(savedRecordingPath);
      _showMessage('Tugas voice note tidak ditemukan.');
      return false;
    }

    final task = _tasks[taskIndex];
    final updatedTask = task.copyWith(
      voiceNotePath: savedRecordingPath,
      voiceNoteDurationSeconds: duration,
    );
    try {
      await _updateTask(updatedTask, task);
    } on Exception catch (error) {
      try {
        await TaskVoiceNoteService.deleteRecording(savedRecordingPath);
      } on Exception catch (cleanupError) {
        _showMessage(
          'Voice note gagal disimpan dan file rekaman tidak dapat dibersihkan: '
          '$cleanupError',
        );
        return false;
      }
      _showMessage('Gagal menyimpan voice note: $error');
      return false;
    }

    _showMessage('Voice note berhasil disimpan.');
    return true;
  }

  Future<void> _updateTask(Task updatedTask, Task previousTask) async {
    await widget.onTaskUpdated(updatedTask, previousTask);
    if (!mounted) return;
    setState(() {
      final index = _tasks.indexWhere((task) => task.id == previousTask.id);
      if (index == -1) {
        _tasks.add(updatedTask);
      } else {
        _tasks[index] = updatedTask;
      }
    });
  }

  Future<void> _deleteVoiceNote(Task task) async {
    final updatedTask = task.copyWith(clearVoiceNote: true);
    await _updateTask(updatedTask, task);
    _showMessage('Voice note berhasil dihapus.');
  }

  Future<void> _openPlayback(Task task) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => VoiceNotePlaybackScreen(
          task: task,
          onDelete: () => _deleteVoiceNote(task),
        ),
      ),
    );
  }

  Future<void> _close() async {
    if (_isRecording && !await _stopRecording()) return;
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final notes = _visibleNotes;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _background,
        systemNavigationBarColor: _background,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: PopScope<void>(
        canPop: !_isRecording,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _isRecording) unawaited(_close());
        },
        child: Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            backgroundColor: _background,
            foregroundColor: AppColors.ink,
            leading: IconButton(
              tooltip: 'Kembali',
              onPressed: _close,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            title: const Text(
              'Rekaman',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w400),
            ),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: AppColors.ink),
                  decoration: InputDecoration(
                    hintText: 'Cari seluruh rekaman',
                    hintStyle: const TextStyle(color: AppColors.mutedInk),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.mutedInk,
                    ),
                    filled: true,
                    fillColor: _card,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _FilterTab(
                      label: 'Semua',
                      selected: _selectedFilter == 0,
                      onTap: () => setState(() => _selectedFilter = 0),
                    ),
                    _FilterTab(
                      label: 'Tugas ini',
                      selected: _selectedFilter == 1,
                      onTap: () => setState(() => _selectedFilter = 1),
                    ),
                    _FilterTab(
                      label: 'Tugas lain',
                      selected: _selectedFilter == 2,
                      onTap: () => setState(() => _selectedFilter = 2),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: notes.isEmpty
                    ? _EmptyVoiceNotes(
                        hasAnyNotes: _tasks.any(
                          (task) => task.voiceNotePath != null,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount: notes.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final task = notes[index];
                          return _VoiceNoteTile(
                            task: task,
                            durationLabel: _formatDuration(
                              task.voiceNoteDurationSeconds ?? 0,
                            ),
                            onTap: () => _openPlayback(task),
                          );
                        },
                      ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _isRecording
                        ? 'Merekam ${_formatDuration(_recordingSeconds)}'
                        : 'Voice note untuk: ${_targetTask.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.mutedInk,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: _accent,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _isRecording ? _stopRecording : _startRecording,
                      child: SizedBox(
                        width: 72,
                        height: 72,
                        child: Icon(
                          _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 6),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.primarySoft : Colors.transparent,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.primary : AppColors.mutedInk,
                fontSize: 14,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyVoiceNotes extends StatelessWidget {
  const _EmptyVoiceNotes({required this.hasAnyNotes});

  final bool hasAnyNotes;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.graphic_eq_rounded,
              size: 48,
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
            Text(
              hasAnyNotes
                  ? 'Tidak ada rekaman yang cocok.'
                  : 'Belum ada voice note.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tekan tombol rekam untuk mencatat suara tugas ini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.mutedInk, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoiceNoteTile extends StatelessWidget {
  const _VoiceNoteTile({
    required this.task,
    required this.durationLabel,
    required this.onTap,
  });

  final Task task;
  final String durationLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primarySoft,
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${task.course}  •  $durationLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.mutedInk,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.mutedInk,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class VoiceNotePlaybackScreen extends StatefulWidget {
  const VoiceNotePlaybackScreen({
    super.key,
    required this.task,
    required this.onDelete,
  });

  final Task task;
  final Future<void> Function() onDelete;

  @override
  State<VoiceNotePlaybackScreen> createState() =>
      _VoiceNotePlaybackScreenState();
}

class _VoiceNotePlaybackScreenState extends State<VoiceNotePlaybackScreen> {
  static const _background = AppColors.canvas;
  static const _accent = AppColors.primary;

  final AudioPlayer _player = AudioPlayer();
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;
  double _playbackRate = 1;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() => _isPlaying = state == PlayerState.playing);
    });
    _player.onPositionChanged.listen((position) {
      if (!mounted) return;
      setState(() => _position = position);
    });
    _player.onDurationChanged.listen((duration) {
      if (!mounted) return;
      setState(() => _duration = duration);
    });
  }

  @override
  void dispose() {
    unawaited(_player.dispose());
    super.dispose();
  }

  String _formatPreciseDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    final hundredths = (duration.inMilliseconds % 1000 ~/ 10)
        .toString()
        .padLeft(2, '0');
    return '$minutes:$seconds.$hundredths';
  }

  Future<void> _togglePlayback() async {
    final path = widget.task.voiceNotePath;
    if (path == null) return;
    try {
      if (_isPlaying) {
        await _player.pause();
      } else {
        if (_duration > Duration.zero && _position >= _duration) {
          await _player.seek(Duration.zero);
        }
        await _player.play(kIsWeb ? UrlSource(path) : DeviceFileSource(path));
      }
    } on Exception catch (error) {
      _showMessage('Voice note tidak dapat diputar: $error');
    }
  }

  Future<void> _seekBy(int seconds) async {
    if (_duration <= Duration.zero) return;
    final milliseconds = (_position.inMilliseconds + seconds * 1000).clamp(
      0,
      _duration.inMilliseconds,
    );
    await _player.seek(Duration(milliseconds: milliseconds));
  }

  Future<void> _seekTo(double value) async {
    if (_duration <= Duration.zero) return;
    await _player.seek(
      Duration(milliseconds: (value * _duration.inMilliseconds).round()),
    );
  }

  Future<void> _changePlaybackRate() async {
    const rates = [1.0, 1.25, 1.5, 2.0];
    final nextIndex = (rates.indexOf(_playbackRate) + 1) % rates.length;
    final nextRate = rates[nextIndex];
    try {
      await _player.setPlaybackRate(nextRate);
      if (mounted) setState(() => _playbackRate = nextRate);
    } on Exception catch (error) {
      _showMessage('Kecepatan pemutaran tidak dapat diubah: $error');
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus voice note?'),
        content: const Text('Rekaman ini akan dihapus dari tugas.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _player.stop();
      await widget.onDelete();
      if (mounted) Navigator.pop(context);
    } on Exception catch (error) {
      _showMessage('Gagal menghapus voice note: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final durationMilliseconds = _duration.inMilliseconds;
    final progress = durationMilliseconds == 0
        ? 0.0
        : (_position.inMilliseconds / durationMilliseconds).clamp(0.0, 1.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _background,
        systemNavigationBarColor: _background,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          backgroundColor: _background,
          foregroundColor: AppColors.ink,
          title: Text(
            widget.task.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w500),
          ),
          centerTitle: true,
          actions: [
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'delete') _delete();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'delete', child: Text('Hapus rekaman')),
              ],
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: 20),
              Text(
                _formatPreciseDuration(_position),
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 56,
                  fontWeight: FontWeight.w300,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${widget.task.course}  •  ${_formatPreciseDuration(_duration)}',
                style: const TextStyle(color: AppColors.mutedInk, fontSize: 14),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 210,
                width: double.infinity,
                child: CustomPaint(
                  painter: _VoiceWaveformPainter(progress: progress),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Slider(
                  value: progress,
                  onChanged: durationMilliseconds == 0 ? null : _seekTo,
                  activeColor: _accent,
                  inactiveColor: AppColors.line,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatPreciseDuration(_position),
                      style: const TextStyle(color: AppColors.mutedInk),
                    ),
                    Text(
                      _formatPreciseDuration(_duration),
                      style: const TextStyle(color: AppColors.mutedInk),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: _changePlaybackRate,
                    child: Text(
                      '${_playbackRate}x\nKecepatan',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.mutedInk),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Mundur 3 detik',
                    onPressed: () => _seekBy(-3),
                    icon: const Icon(
                      Icons.replay_5_rounded,
                      color: AppColors.mutedInk,
                      size: 32,
                    ),
                  ),
                  Material(
                    color: AppColors.primarySoft,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _togglePlayback,
                      child: SizedBox(
                        width: 76,
                        height: 76,
                        child: Icon(
                          _isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: _accent,
                          size: 42,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Maju 3 detik',
                    onPressed: () => _seekBy(3),
                    icon: const Icon(
                      Icons.forward_5_rounded,
                      color: AppColors.mutedInk,
                      size: 32,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus rekaman',
                    onPressed: _delete,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.mutedInk,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _VoiceWaveformPainter extends CustomPainter {
  const _VoiceWaveformPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const barCount = 78;
    final step = size.width / barCount;
    final centerY = size.height / 2;
    for (var index = 0; index < barCount; index++) {
      final wave =
          (math.sin(index * 2.13).abs() * 0.7 +
                  math.sin(index * 0.43).abs() * 0.3)
              .clamp(0.08, 1.0);
      final barHeight = 8 + wave * size.height * 0.78;
      final x = step * index + step / 2;
      final paint = Paint()
        ..color = index / barCount <= progress
            ? AppColors.primary
            : AppColors.line
        ..strokeWidth = math.max(1.5, step * 0.34)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(x, centerY - barHeight / 2),
        Offset(x, centerY + barHeight / 2),
        paint,
      );
    }

    final markerX = size.width * progress;
    final markerPaint = Paint()
      ..color = AppColors.coral
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(markerX, 0),
      Offset(markerX, size.height),
      markerPaint,
    );
    canvas.drawCircle(Offset(markerX, 2), 4, markerPaint);
    canvas.drawCircle(Offset(markerX, size.height - 2), 4, markerPaint);
  }

  @override
  bool shouldRepaint(_VoiceWaveformPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
