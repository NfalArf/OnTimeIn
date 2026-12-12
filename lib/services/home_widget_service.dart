import 'package:home_widget/home_widget.dart';

import '../models/task.dart';
import 'home_widget_platform_io.dart'
    if (dart.library.js_interop) 'home_widget_platform_web.dart'
    as platform;

class HomeWidgetService {
  HomeWidgetService._();

  static const _providerName =
      'com.example.nama_project.TaskSummaryWidgetProvider';

  static Future<void> updateTaskSummary(Iterable<Task> tasks) async {
    if (!platform.isAndroid) return;

    final allTasks = tasks.toList();
    final pendingTasks = allTasks.where((task) => !task.isCompleted).toList()
      ..sort((first, second) => first.deadline.compareTo(second.deadline));

    final widgetValues = <Future<bool?>>[
      HomeWidget.saveWidgetData('pending_count', pendingTasks.length),
      HomeWidget.saveWidgetData(
        'completed_count',
        allTasks.length - pendingTasks.length,
      ),
    ];
    for (var index = 0; index < 3; index++) {
      final task = index < pendingTasks.length ? pendingTasks[index] : null;
      widgetValues.addAll([
        HomeWidget.saveWidgetData('task_${index + 1}_id', task?.id ?? 0),
        HomeWidget.saveWidgetData('task_${index + 1}_title', task?.title ?? ''),
        HomeWidget.saveWidgetData(
          'task_${index + 1}_course',
          task?.course ?? '',
        ),
        HomeWidget.saveWidgetData(
          'task_${index + 1}_deadline',
          task?.deadline.millisecondsSinceEpoch ?? 0,
        ),
      ]);
    }

    final savedValues = await Future.wait<bool?>(widgetValues);
    if (savedValues.any((saved) => saved == false)) {
      throw Exception('Data widget tidak berhasil disimpan.');
    }

    final updated = await HomeWidget.updateWidget(
      qualifiedAndroidName: _providerName,
    );
    if (updated == false) {
      throw Exception('Widget ringkasan tugas tidak berhasil diperbarui.');
    }
  }
}
