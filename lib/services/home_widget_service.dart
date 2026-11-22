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
    final closestTask = pendingTasks.isEmpty ? null : pendingTasks.first;

    final savedValues = await Future.wait<bool?>([
      HomeWidget.saveWidgetData('pending_count', pendingTasks.length),
      HomeWidget.saveWidgetData(
        'completed_count',
        allTasks.length - pendingTasks.length,
      ),
      HomeWidget.saveWidgetData('closest_title', closestTask?.title ?? ''),
      HomeWidget.saveWidgetData('closest_course', closestTask?.course ?? ''),
      HomeWidget.saveWidgetData(
        'closest_deadline',
        closestTask?.deadline.millisecondsSinceEpoch ?? 0,
      ),
    ]);
    if (savedValues.any((saved) => saved == false)) {
      throw Exception('Data widget tidak berhasil disimpan.');
    }

    final updated = await HomeWidget.updateWidget(androidName: _providerName);
    if (updated == false) {
      throw Exception('Widget ringkasan tugas tidak berhasil diperbarui.');
    }
  }
}
