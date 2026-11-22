import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<String> createRecordingPath(int taskId) async {
  final directory = await getApplicationSupportDirectory();
  return '${directory.path}${Platform.pathSeparator}'
      'task-voice-note-$taskId-${DateTime.now().microsecondsSinceEpoch}.m4a';
}

Future<void> deleteRecording(String path) async {
  final file = File(path);
  if (await file.exists()) await file.delete();
}
