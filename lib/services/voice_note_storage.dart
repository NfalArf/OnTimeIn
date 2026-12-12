import 'voice_note_storage_io.dart'
    if (dart.library.js_interop) 'voice_note_storage_web.dart'
    as platform;

class VoiceNoteStorage {
  VoiceNoteStorage._();

  static Future<String> createRecordingPath() => platform.createRecordingPath();

  static Future<void> delete(String path) => platform.delete(path);
}
