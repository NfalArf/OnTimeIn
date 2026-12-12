class VoiceNote {
  const VoiceNote({
    required this.id,
    required this.filePath,
    required this.recordedAt,
    required this.durationSeconds,
  });

  final String id;
  final String filePath;
  final DateTime recordedAt;
  final int durationSeconds;

  factory VoiceNote.fromJson(Map<String, dynamic> json) => VoiceNote(
    id: json['id'] as String,
    filePath: json['filePath'] as String,
    recordedAt: DateTime.parse(json['recordedAt'] as String),
    durationSeconds: json['durationSeconds'] as int,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'filePath': filePath,
    'recordedAt': recordedAt.toIso8601String(),
    'durationSeconds': durationSeconds,
  };
}
