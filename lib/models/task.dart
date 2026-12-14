import 'focus_log.dart';
import 'scratchpad.dart';
import 'voice_note.dart';

enum TaskPriority { high, medium, normal }

class Task {
  const Task({
    required this.title,
    required this.course,
    required this.deadline,
    required this.priority,
    this.id = 0,
    this.courseId,
    this.isCompleted = false,
    this.scratchpad,
    this.focusLogs = const [],
    this.attachmentPath,
    this.voiceNotePath,
    this.voiceNoteDurationSeconds,
    this.note = '',
    this.voiceNotes = const [],
  });

  final int id;
  final String? courseId;
  final String title;
  final String course;
  final DateTime deadline;
  final TaskPriority priority;
  final bool isCompleted;
  final Scratchpad? scratchpad;
  final List<FocusLog> focusLogs;
  final String? attachmentPath;
  final String? voiceNotePath;
  final int? voiceNoteDurationSeconds;
  final String note;
  final List<VoiceNote> voiceNotes;

  factory Task.fromJson(Map<String, dynamic> json) {
    final priorityName = json['priority'];

    final priority = TaskPriority.values.where(
      (value) => value.name == priorityName,
    );

    if (priority.isEmpty) {
      throw FormatException('Prioritas tugas tidak dikenal: $priorityName');
    }

    return Task(
      id: json['id'] as int,
      courseId: json['courseId'] as String?,
      title: json['title'] as String,
      course: json['course'] as String,
      deadline: DateTime.parse(json['deadline'] as String),
      priority: priority.first,
      isCompleted: json['isCompleted'] as bool? ?? false,
      scratchpad: json['scratchpad'] == null
          ? null
          : Scratchpad.fromJson(
              Map<String, dynamic>.from(json['scratchpad'] as Map),
            ),
      focusLogs: (json['focusLogs'] as List<dynamic>? ?? const [])
          .map(
            (value) =>
                FocusLog.fromJson(Map<String, dynamic>.from(value as Map)),
          )
          .toList(),
      attachmentPath: json['attachmentPath'] as String?,
      voiceNotePath: json['voiceNotePath'] as String?,
      voiceNoteDurationSeconds: json['voiceNoteDurationSeconds'] as int?,
      note: json['note'] as String? ?? '',
      voiceNotes: (json['voiceNotes'] as List<dynamic>? ?? const [])
          .map(
            (value) =>
                VoiceNote.fromJson(Map<String, dynamic>.from(value as Map)),
          )
          .toList(),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'courseId': courseId,
    'title': title,
    'course': course,
    'deadline': deadline.toIso8601String(),
    'priority': priority.name,
    'isCompleted': isCompleted,
    'scratchpad': scratchpad?.toJson(),
    'focusLogs': focusLogs.map((log) => log.toJson()).toList(),
    'attachmentPath': attachmentPath,
    'voiceNotePath': voiceNotePath,
    'voiceNoteDurationSeconds': voiceNoteDurationSeconds,
    'note': note,
    'voiceNotes': voiceNotes.map((voiceNote) => voiceNote.toJson()).toList(),
  };

  // =====================================================
  // BACKEND API JSON
  // =====================================================

  factory Task.fromApiJson(Map<String, dynamic> json) {
    final priorityName = json['priority']?.toString() ?? 'normal';

    final priority = TaskPriority.values.firstWhere(
      (value) => value.name == priorityName,
      orElse: () => TaskPriority.normal,
    );

    final completedValue = json['is_completed'] ?? json['isCompleted'];

    return Task(
      id: (json['id'] as num).toInt(),
      courseId: json['course_id']?.toString() ?? json['courseId']?.toString(),
      title: json['title'] as String,
      course: json['course'] as String,
      deadline: DateTime.parse(json['deadline'] as String).toLocal(),
      priority: priority,
      isCompleted:
          completedValue == true ||
          completedValue == 1 ||
          completedValue == '1',
      note: json['note'] as String? ?? '',
    );
  }

  // =====================================================
  // COPY WITH
  // =====================================================

  Task copyWith({
    int? id,
    String? courseId,
    String? title,
    String? course,
    DateTime? deadline,
    TaskPriority? priority,
    bool? isCompleted,
    Scratchpad? scratchpad,
    bool clearScratchpad = false,
    List<FocusLog>? focusLogs,
    String? attachmentPath,
    bool clearAttachment = false,
    String? voiceNotePath,
    int? voiceNoteDurationSeconds,
    bool clearVoiceNote = false,
    String? note,
    List<VoiceNote>? voiceNotes,
  }) {
    return Task(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      course: course ?? this.course,
      deadline: deadline ?? this.deadline,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      scratchpad: clearScratchpad ? null : scratchpad ?? this.scratchpad,
      focusLogs: focusLogs ?? this.focusLogs,
      attachmentPath: clearAttachment
          ? null
          : attachmentPath ?? this.attachmentPath,
      voiceNotePath: clearVoiceNote
          ? null
          : voiceNotePath ?? this.voiceNotePath,
      voiceNoteDurationSeconds: clearVoiceNote
          ? null
          : voiceNoteDurationSeconds ?? this.voiceNoteDurationSeconds,
      note: note ?? this.note,
      voiceNotes: voiceNotes ?? this.voiceNotes,
    );
  }
}
