import '../models/task.dart';
import 'task_date_windows.dart';

class TaskManagement {
  TaskManagement._();

  static TaskPriority priorityFor(Task task, {DateTime? now}) {
    if (task.isCompleted) return TaskPriority.normal;

    final timeUntilDeadline = task.deadline.difference(now ?? DateTime.now());
    if (timeUntilDeadline.isNegative ||
        timeUntilDeadline <= const Duration(hours: 24)) {
      return TaskPriority.high;
    }
    if (timeUntilDeadline <= const Duration(days: 3)) {
      return TaskPriority.medium;
    }
    return TaskPriority.normal;
  }

  static List<Task> filterAndSort(
    Iterable<Task> tasks, {
    String? course,
    bool? isCompleted,
    TaskPriority? priority,
    DateTime? now,
  }) {
    final filtered =
        tasks.where((task) {
            return (course == null || task.course == course) &&
                (isCompleted == null || task.isCompleted == isCompleted) &&
                (priority == null || priorityFor(task, now: now) == priority);
          }).toList()
          ..sort((first, second) => first.deadline.compareTo(second.deadline));
    return filtered;
  }

  static String? deadlineIndicator(Task task, {DateTime? now}) {
    if (task.isCompleted) return null;

    final currentTime = now ?? DateTime.now();
    if (task.deadline.isBefore(currentTime)) return 'Terlambat';

    final daysUntilDeadline = TaskDateWindows.dateOnly(task.deadline)
        .difference(TaskDateWindows.dateOnly(currentTime))
        .inDays;
    return switch (daysUntilDeadline) {
      0 => 'Deadline hari ini',
      1 => 'Deadline besok',
      2 || 3 => '$daysUntilDeadline hari lagi',
      _ => null,
    };
  }
}
