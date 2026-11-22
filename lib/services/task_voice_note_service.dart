import 'task_voice_note_service_io.dart'
    if (dart.library.js_interop) 'task_voice_note_service_web.dart'
    as platform;

class TaskVoiceNoteService {
  TaskVoiceNoteService._();

  static Future<String> createRecordingPath(int taskId) =>
      platform.createRecordingPath(taskId);

  static Future<void> deleteRecording(String path) =>
      platform.deleteRecording(path);
}
