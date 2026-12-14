import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';

import '../data/group_repository.dart';
import '../models/group_session.dart';
import '../models/scratchpad.dart';
import '../models/task.dart';
import '../models/voice_note.dart';
import '../routes/app_routes.dart';
import '../services/task_voice_note_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/date_formatter.dart';
import '../utils/task_management.dart';
import '../widgets/scratchpad_sketch.dart';
import '../widgets/task_attachment_image.dart';
import 'focus_timer_screen.dart';
import 'group/create_session_screen.dart';
import 'scratchpad_screen.dart';
import 'voice_notes_screen.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.task});

  final Task task;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late Task _task = widget.task;
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  final Stopwatch _recordingStopwatch = Stopwatch();
  Timer? _recordingTimer;
  bool _isRecording = false;
  bool _isPlaying = false;
  String? _recordingPath;
  int _recordingSeconds = 0;
  FocusTimerSession? _activeFocusSession;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _isPlaying = state == PlayerState.playing);
    });
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _activeFocusSession?.dispose();
    unawaited(_recorder.dispose());
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _close() async {
    if (_isRecording) {
      await _stopVoiceNote();
      if (!mounted || _isRecording) return;
    }
    if (!mounted) return;
    final session = _activeFocusSession;
    if (session != null) {
      _task = session.finish();
      _activeFocusSession = null;
      session.dispose();
    }
    Navigator.pop(context, _task);
  }

  Future<void> _startVoiceNote() async {
    if (kIsWeb) {
      _showMessage('Perekaman voice note tersedia di aplikasi Android.');
      return;
    }

    try {
      await _player.stop();
      if (!await _recorder.hasPermission()) {
        _showMessage('Izin mikrofon diperlukan untuk merekam voice note.');
        return;
      }
      final path = await TaskVoiceNoteService.createRecordingPath(_task.id);
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      _recordingPath = path;
      _recordingStopwatch
        ..reset()
        ..start();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(
            () => _recordingSeconds = _recordingStopwatch.elapsed.inSeconds,
          );
        }
      });
      setState(() => _isRecording = true);
    } on Exception catch (error) {
      _showMessage('Gagal memulai rekaman: $error');
    }
  }

  Future<void> _stopVoiceNote() async {
    try {
      final path = await _recorder.stop();
      _recordingStopwatch.stop();
      _recordingTimer?.cancel();
      _recordingTimer = null;
      final savedPath = path ?? _recordingPath;
      if (savedPath == null) {
        throw FormatException('File rekaman tidak ditemukan.');
      }

      final duration = _recordingStopwatch.elapsed.inSeconds;
      setState(() {
        _isRecording = false;
        _recordingSeconds = duration;
        _task = _task.copyWith(
          voiceNotePath: savedPath,
          voiceNoteDurationSeconds: duration,
        );
      });
      _showMessage('Voice note berhasil disimpan.');
    } on Exception catch (error) {
      _showMessage('Gagal menyimpan voice note: $error');
    }
  }

  Future<void> _toggleVoiceNotePlayback() async {
    final path = _task.voiceNotePath;
    if (path == null) return;
    try {
      if (_isPlaying) {
        await _player.pause();
      } else {
        await _player.play(kIsWeb ? UrlSource(path) : DeviceFileSource(path));
      }
    } on Exception catch (error) {
      _showMessage('Voice note tidak dapat diputar: $error');
    }
  }

  Future<void> _deleteVoiceNote() async {
    if (_task.voiceNotePath == null) return;
    try {
      await _player.stop();
      setState(() => _task = _task.copyWith(clearVoiceNote: true));
      _showMessage('Voice note berhasil dihapus.');
    } on Exception catch (error) {
      _showMessage('Gagal menghapus voice note: $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatRecordingDuration(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainder';
  }

  Future<void> _bukaScratchpad() async {
    final result = await Navigator.push<ScratchpadEditResult>(
      context,
      MaterialPageRoute<ScratchpadEditResult>(
        builder: (_) => ScratchpadScreen(
          initialScratchpad: _task.scratchpad,
          taskTitle: _task.title,
        ),
      ),
    );
    if (!mounted || result == null) return;

    setState(
      () => _task = _task.copyWith(
        scratchpad: result.scratchpad,
        clearScratchpad: result.isDeleted,
      ),
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            result.isDeleted
                ? 'Scratchpad berhasil dihapus'
                : 'Scratchpad berhasil disimpan',
          ),
        ),
      );
  }

  Future<void> _mulaiFocus() async {
    final session = _activeFocusSession ?? FocusTimerSession(_task);
    if (_activeFocusSession == null) {
      setState(() => _activeFocusSession = session);
    }
    await _openFocusTimer(session);
  }

  Future<void> _openFocusTimer(FocusTimerSession session) async {
    final updatedTask = await Navigator.push<Task>(
      context,
      MaterialPageRoute<Task>(
        builder: (_) => FocusTimerScreen(task: _task, session: session),
      ),
    );
    if (!mounted || updatedTask == null) return;

    setState(() {
      _task = updatedTask;
      if (identical(_activeFocusSession, session)) {
        _activeFocusSession = null;
      }
    });
    session.dispose();
  }

  void _finishMiniFocus(FocusTimerSession session) {
    if (!identical(_activeFocusSession, session)) return;
    final updatedTask = session.finish();
    setState(() {
      _task = updatedTask;
      _activeFocusSession = null;
    });
    session.dispose();
  }

  String _formatFocusTime(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) return '$hours jam $minutes menit';
    return '$minutes menit';
  }

  Future<void> _bukaFormCatatan() async {
    final hasil = await Navigator.pushNamed<String>(
      context,
      AppRoutes.catatanForm,
      arguments: _task.note,
    );

    if (!mounted || hasil == null) return;

    setState(() => _task = _task.copyWith(note: hasil));

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Catatan berhasil disimpan')));
  }

  Future<void> _bukaVoiceNotes() async {
    final voiceNotes = await Navigator.push<List<VoiceNote>>(
      context,
      MaterialPageRoute<List<VoiceNote>>(
        builder: (_) => VoiceNotesScreen(
          taskTitle: _task.title,
          initialVoiceNotes: _task.voiceNotes,
        ),
      ),
    );
    if (!mounted || voiceNotes == null) return;
    setState(() => _task = _task.copyWith(voiceNotes: voiceNotes));
  }

  Future<void> _bukaBuatSesiKumpul() async {
    final newSession = await Navigator.push<GroupSession>(
      context,
      MaterialPageRoute<GroupSession>(
        builder: (_) => CreateSessionScreen(tasks: [_task]),
      ),
    );

    if (newSession != null && mounted) {
      GroupRepository.instance.addSession(newSession);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sesi "${newSession.title}" berhasil dibuat untuk tugas ini!',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scratchpad = _task.scratchpad;
    final totalFocusSeconds = _task.focusLogs.fold<int>(
      0,
      (total, log) => total + log.durationSeconds,
    );

    return PopScope<Task>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: AppColors.canvas,
            appBar: AppBar(
              title: const Text('Task Detail'),
              leading: IconButton(
                onPressed: _close,
                tooltip: 'Kembali',
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            body: ListView(
              padding: const EdgeInsets.all(AppSpacing.page),
              children: [
                Text(_task.title, style: AppTextStyles.heading),
                const SizedBox(height: AppSpacing.xl),
                _DetailRow(label: 'Course', value: _task.course),
                const SizedBox(height: AppSpacing.lg),
                _DetailRow(
                  label: 'Deadline',
                  value: formatTaskDeadline(_task.deadline),
                ),
                const SizedBox(height: AppSpacing.lg),
                _DetailRow(
                  label: 'Priority',
                  value: TaskManagement.priorityFor(_task).name,
                ),
                if (_task.attachmentPath case final attachmentPath?) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text('Foto soal', style: AppTextStyles.title),
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.smallRadius),
                    child: TaskAttachmentImage(
                      location: attachmentPath,
                      height: 220,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Text(
                        'Foto lampiran tidak dapat dibuka.',
                        style: AppTextStyles.caption,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                _DetailRow(
                  label: 'Status',
                  value: _task.isCompleted ? 'Completed' : 'Not completed',
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Voice Note', style: AppTextStyles.title),
                const SizedBox(height: AppSpacing.sm),
                if (_task.voiceNotePath != null) ...[
                  Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: _isPlaying
                            ? 'Jeda voice note'
                            : 'Putar voice note',
                        onPressed: _toggleVoiceNotePlayback,
                        icon: Icon(
                          _isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Voice note tersimpan'
                          '${_task.voiceNoteDurationSeconds == null ? '' : ' • ${_formatRecordingDuration(_task.voiceNoteDurationSeconds!)}'}',
                          style: AppTextStyles.body,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus voice note',
                        onPressed: _deleteVoiceNote,
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    ],
                  ),
                ] else
                  const Text(
                    'Rekam instruksi suara untuk tugas ini.',
                    style: AppTextStyles.caption,
                  ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton.tonalIcon(
                  onPressed: _isRecording ? _stopVoiceNote : _startVoiceNote,
                  icon: Icon(
                    _isRecording ? Icons.stop_circle_outlined : Icons.mic_none,
                  ),
                  label: Text(
                    _isRecording
                        ? 'Simpan rekaman ${_formatRecordingDuration(_recordingSeconds)}'
                        : _task.voiceNotePath == null
                        ? 'Rekam Voice Note'
                        : 'Rekam Ulang',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: _bukaVoiceNotes,
                  icon: const Icon(Icons.library_music_outlined),
                  label: Text('Voice Note (${_task.voiceNotes.length})'),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Catatan: ${_task.note.isEmpty ? 'Belum ada catatan.' : _task.note}',
                  style: AppTextStyles.body,
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Scratchpad', style: AppTextStyles.title),
                const SizedBox(height: AppSpacing.sm),
                if (scratchpad?.hasContent == true) ...[
                  if (scratchpad!.idea.trim().isNotEmpty)
                    Text(scratchpad.idea, style: AppTextStyles.body),
                  if (scratchpad.reference.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SelectableText(
                      'Referensi: ${scratchpad.reference}',
                      style: AppTextStyles.body,
                    ),
                  ],
                  if (scratchpad.referenceUrl.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.link_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: SelectableText(
                            scratchpad.referenceUrl,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (scratchpad.strokes.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    ScratchpadSketch(
                      strokes: scratchpad.strokes,
                      strokeColors: scratchpad.strokeColors,
                      strokeWidths: scratchpad.strokeWidths,
                      width: double.infinity,
                      height: 160,
                    ),
                  ],
                ] else
                  const Text(
                    'Belum ada ide, referensi, atau sketsa.',
                    style: AppTextStyles.caption,
                  ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: _bukaScratchpad,
                  icon: const Icon(Icons.draw_outlined),
                  label: Text(
                    scratchpad?.hasContent == true
                        ? 'Edit Scratchpad'
                        : 'Tambah Scratchpad',
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Focus', style: AppTextStyles.title),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${_formatFocusTime(totalFocusSeconds)} tercatat '
                  'dalam ${_task.focusLogs.length} sesi.',
                  style: AppTextStyles.body,
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton.icon(
                  onPressed: _mulaiFocus,
                  icon: const Icon(Icons.timer_outlined),
                  label: const Text('Mulai Focus Timer'),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.tonalIcon(
                  onPressed: _bukaFormCatatan,
                  icon: const Icon(Icons.edit_note),
                  label: Text(
                    _task.note.isEmpty ? 'Tulis Catatan' : 'Edit Catatan',
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Kolaborasi Kelompok', style: AppTextStyles.title),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'Rencanakan pertemuan kumpul bersama kelompok untuk tugas ini.',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: _bukaBuatSesiKumpul,
                  icon: const Icon(Icons.groups_outlined),
                  label: const Text('Buat Sesi Kumpul Kelompok'),
                ),
              ],
            ),
          ),
          if (_activeFocusSession case final session?)
            Positioned(
              left: AppSpacing.lg,
              bottom: AppSpacing.sm,
              child: MiniFocusTimer(
                session: session,
                onOpen: () => _openFocusTimer(session),
                onFinish: () => _finishMiniFocus(session),
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: AppSpacing.xs),
        Text(value, style: AppTextStyles.body),
      ],
    );
  }
}
