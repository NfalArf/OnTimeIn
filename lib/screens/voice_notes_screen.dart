import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';

import '../models/voice_note.dart';
import '../services/voice_note_storage.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

class VoiceNotesScreen extends StatefulWidget {
  const VoiceNotesScreen({
    super.key,
    required this.taskTitle,
    required this.initialVoiceNotes,
  });

  final String taskTitle;
  final List<VoiceNote> initialVoiceNotes;

  @override
  State<VoiceNotesScreen> createState() => _VoiceNotesScreenState();
}

class _VoiceNotesScreenState extends State<VoiceNotesScreen> {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  late final List<VoiceNote> _voiceNotes = List.of(widget.initialVoiceNotes);
  StreamSubscription<void>? _playbackSubscription;
  Timer? _recordingTimer;
  String? _playingId;
  DateTime? _recordingStartedAt;
  int _recordingSeconds = 0;
  bool _isRecording = false;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _playbackSubscription = _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingId = null);
    });
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _playbackSubscription?.cancel();
    unawaited(_recorder.dispose());
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _startRecording() async {
    if (kIsWeb) {
      _showMessage('Perekaman voice note tersedia di aplikasi Android/iOS.');
      return;
    }

    try {
      if (!await _recorder.hasPermission()) {
        _showMessage('Izin mikrofon belum diberikan.');
        return;
      }

      final path = await VoiceNoteStorage.createRecordingPath();
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: path,
      );
      if (!mounted) return;

      setState(() {
        _recordingStartedAt = DateTime.now();
        _recordingSeconds = 0;
        _isRecording = true;
      });
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordingSeconds++);
      });
    } on Exception catch (error) {
      _showMessage('Gagal memulai perekaman: $error');
    }
  }

  Future<void> _stopRecording() async {
    if (!_isRecording) return;
    _recordingTimer?.cancel();

    try {
      final path = await _recorder.stop();
      final startedAt = _recordingStartedAt;
      if (!mounted) return;

      setState(() {
        _isRecording = false;
        _recordingStartedAt = null;
      });

      if (path == null || startedAt == null || _recordingSeconds == 0) {
        if (path != null) await VoiceNoteStorage.delete(path);
        _showMessage('Rekaman terlalu singkat dan tidak disimpan.');
        return;
      }

      setState(() {
        _voiceNotes.insert(
          0,
          VoiceNote(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            filePath: path,
            recordedAt: startedAt,
            durationSeconds: DateTime.now().difference(startedAt).inSeconds,
          ),
        );
      });
      _showMessage('Voice note berhasil disimpan.');
    } on Exception catch (error) {
      _showMessage('Gagal menyimpan voice note: $error');
    }
  }

  Future<void> _play(VoiceNote voiceNote) async {
    try {
      if (_playingId == voiceNote.id) {
        await _player.pause();
        setState(() => _playingId = null);
        return;
      }

      await _player.stop();
      await _player.play(DeviceFileSource(voiceNote.filePath));
      setState(() => _playingId = voiceNote.id);
    } on Exception catch (error) {
      _showMessage('Gagal memutar voice note: $error');
    }
  }

  Future<void> _delete(VoiceNote voiceNote) async {
    try {
      await VoiceNoteStorage.delete(voiceNote.filePath);
      if (!mounted) return;
      setState(
        () => _voiceNotes.removeWhere((item) => item.id == voiceNote.id),
      );
      if (_playingId == voiceNote.id) {
        await _player.stop();
        if (mounted) setState(() => _playingId = null);
      }
    } on Exception catch (error) {
      _showMessage('Gagal menghapus voice note: $error');
    }
  }

  Future<void> _close() async {
    if (_isClosing) return;
    _isClosing = true;
    if (_isRecording) await _stopRecording();
    if (mounted) Navigator.pop(context, List<VoiceNote>.of(_voiceNotes));
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDuration(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainder';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<List<VoiceNote>>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_close());
      },
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          title: const Text('Voice Note'),
          leading: IconButton(
            onPressed: _close,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          actions: [TextButton(onPressed: _close, child: const Text('Simpan'))],
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.page),
          children: [
            Text(widget.taskTitle, style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radius),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  Icon(
                    _isRecording ? Icons.mic : Icons.mic_none_rounded,
                    color: _isRecording ? AppColors.coral : AppColors.primary,
                    size: 36,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _isRecording
                        ? 'Merekam ${_formatDuration(_recordingSeconds)}'
                        : 'Rekam ide atau instruksi tugas',
                    style: AppTextStyles.body,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    onPressed: _isRecording ? _stopRecording : _startRecording,
                    icon: Icon(_isRecording ? Icons.stop : Icons.mic),
                    label: Text(_isRecording ? 'Berhenti' : 'Mulai merekam'),
                  ),
                  if (kIsWeb) ...[
                    const SizedBox(height: AppSpacing.sm),
                    const Text(
                      'Perekaman voice note memerlukan aplikasi Android/iOS.',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Rekaman tersimpan (${_voiceNotes.length})',
              style: AppTextStyles.title,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_voiceNotes.isEmpty)
              const Text(
                'Belum ada voice note untuk tugas ini.',
                style: AppTextStyles.caption,
              )
            else
              for (final voiceNote in _voiceNotes)
                Card(
                  color: AppColors.surface,
                  child: ListTile(
                    leading: IconButton(
                      tooltip: _playingId == voiceNote.id
                          ? 'Jeda rekaman'
                          : 'Putar rekaman',
                      onPressed: () => _play(voiceNote),
                      icon: Icon(
                        _playingId == voiceNote.id
                            ? Icons.pause_circle
                            : Icons.play_circle,
                        color: AppColors.primary,
                        size: 32,
                      ),
                    ),
                    title: Text(
                      'Voice note ${_voiceNotes.length - _voiceNotes.indexOf(voiceNote)}',
                    ),
                    subtitle: Text(
                      '${_formatDuration(voiceNote.durationSeconds)} · '
                      '${voiceNote.recordedAt.day}/'
                      '${voiceNote.recordedAt.month}/'
                      '${voiceNote.recordedAt.year}',
                    ),
                    trailing: IconButton(
                      tooltip: 'Hapus voice note',
                      onPressed: () => _delete(voiceNote),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
