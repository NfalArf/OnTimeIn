import 'package:flutter/foundation.dart'
    show debugPrint, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';

import '../models/task.dart';
import '../utils/task_date_windows.dart';

abstract interface class HomeWidgetSyncService {
  Future<void> sync(List<Task> tasks);
  Future<void> clear();
}

class AndroidHomeWidgetSyncService implements HomeWidgetSyncService {
  static const _channel = MethodChannel('ontimein/home_widget');

  @override
  Future<void> clear() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    try {
      await _channel.invokeMethod<void>('clearSummary');
    } on MissingPluginException catch (error) {
      debugPrint('Widget Android tidak tersedia pada host ini: $error');
    }
  }

  @override
  Future<void> sync(List<Task> tasks) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    final activeTasks = tasks.where((task) => !task.isCompleted).toList()
      ..sort((first, second) => first.deadline.compareTo(second.deadline));
    final nextTask = activeTasks.firstOrNull;
    final daysUntilDeadline = nextTask == null
        ? null
        : TaskDateWindows.dateOnly(nextTask.deadline)
              .difference(TaskDateWindows.dateOnly(DateTime.now()))
              .inDays;

    final countdown = switch (daysUntilDeadline) {
      null => 'Tidak ada deadline aktif',
      < 0 => 'Terlambat ${daysUntilDeadline.abs()} hari',
      0 => 'Deadline hari ini',
      1 => 'Deadline besok',
      _ => '$daysUntilDeadline hari lagi',
    };

    try {
      await _channel.invokeMethod<void>('updateSummary', {
        'taskTitle': nextTask?.title ?? 'Semua tugas selesai',
        'course': nextTask?.course ?? 'OnTimeIn',
        'countdown': countdown,
        'deadlineMillis': nextTask?.deadline.millisecondsSinceEpoch ?? 0,
        'activeTaskCount': activeTasks.length,
      });
    } on MissingPluginException catch (error) {
      debugPrint('Widget Android tidak tersedia pada host ini: $error');
    }
  }
}
