import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<String> createRecordingPath() async {
  final documents = await getApplicationDocumentsDirectory();
  final directory = Directory('${documents.path}/voice_notes');
  await directory.create(recursive: true);
  return '${directory.path}/${DateTime.now().microsecondsSinceEpoch}.m4a';
}

Future<void> delete(String path) async {
  final file = File(path);
  if (await file.exists()) await file.delete();
}
