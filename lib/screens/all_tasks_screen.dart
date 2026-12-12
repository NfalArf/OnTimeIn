
import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/task.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/task_management.dart';
import '../widgets/state_views.dart';
import '../widgets/task_card.dart';
import 'add_task_screen.dart';

class AllTasksScreen extends StatefulWidget {
  const AllTasksScreen({
    super.key,
    required this.tasks,
    required this.onTaskChanged,
    required this.onTaskTap,
    required this.onTaskDeleted,
    required this.courseNames,
    required this.courses,
    required this.onAddTask,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
  });

  final List<Task> tasks;
  final Future<void> Function(Task oldTask, Task updatedTask) onTaskChanged;
  final ValueChanged<Task> onTaskTap;
  final Future<void> Function(Task) onTaskDeleted;
  final List<String> courseNames;
  final List<Course> courses;
  final Future<void> Function() onAddTask;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onRetry;

  @override
  State<AllTasksScreen> createState() => _AllTasksScreenState();
}

class _AllTasksScreenState extends State<AllTasksScreen> {
  String _courseFilter = '';
  int _statusFilter = 0;
  TaskPriority? _priorityFilter;

  @override
  void didUpdateWidget(covariant AllTasksScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (_courseFilter.isNotEmpty &&
        !widget.courseNames.contains(_courseFilter)) {
      _courseFilter = '';
    }
  }

  Future<bool> _changeTask(Task oldTask, Task updatedTask) async {
    try {
      await widget.onTaskChanged(oldTask, updatedTask);

      if (mounted) setState(() {});

      return true;
    } on Exception catch (error) {
      if (!mounted) return false;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui task: $error'),
        ),
      );

      return false;
    }
  }

  Future<void> _editTask(BuildContext context, Task task) async {
    final updatedTask = await Navigator.push<Task>(
      context,
      MaterialPageRoute<Task>(
        builder: (_) => AddTaskScreen(
          initialTask: task,
          courses: widget.courses,
        ),
      ),
    );

    if (updatedTask == null || !context.mounted) return;

    if (!await _changeTask(task, updatedTask) || !context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Task berhasil diperbarui!'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orderedTasks = TaskManagement.filterAndSort(
      widget.tasks,
      course: _courseFilter.isEmpty ? null : _courseFilter,
      priority: _priorityFilter,
      isCompleted: switch (_statusFilter) {
        1 => false,
        2 => true,
        _ => null,
      },
    );

    Widget buildTaskContent() {
      if (widget.isLoading) {
        return const LoadingView();
      }

      final errorMessage = widget.errorMessage;

      if (errorMessage != null) {
        return ErrorView(
          message: errorMessage,
          onRetry: () {
            widget.onRetry();
          },
        );
      }

      if (orderedTasks.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.checklist_rounded,
                  color: AppColors.primary,
                  size: 40,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  widget.tasks.isEmpty
                      ? 'Belum ada tugas'
                      : 'Tidak ada tugas yang cocok dengan filter',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.title,
                ),
                if (widget.tasks.isEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Tambahkan tugas untuk mulai mengatur deadline.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    onPressed: widget.onAddTask,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Tambah tugas'),
                  ),
                ],
              ],
            ),
          ),
        );
      }

      return ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.page),
        itemCount: orderedTasks.length,
        separatorBuilder: (_, _) =>
            const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) {
          final task = orderedTasks[index];

          return TaskCard(
            task: task,
            onChanged: (value) {
              if (value == null) return;

              _changeTask(
                task,
                task.copyWith(isCompleted: value),
              );
            },
            onTap: () => widget.onTaskTap(task),
            onEdit: () => _editTask(context, task),
            showTaskStatus: true,
            showDeadlineStatus: true,
            onDelete: () async {
              await widget.onTaskDeleted(task);

              if (mounted) setState(() {});
            },
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text('All Tasks'),
        backgroundColor: AppColors.canvas,
        actions: [
          IconButton(
            onPressed: widget.isLoading ? null : widget.onAddTask,
            tooltip: 'Tambah tugas',
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _courseFilter,
                    decoration: const InputDecoration(
                      labelText: 'Mata kuliah',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('Semua mata kuliah'),
                      ),
                      ...widget.courseNames.map(
                        (name) => DropdownMenuItem(
                          value: name,
                          child: Text(
                            name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _courseFilter = value ?? '';
                      });
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: _statusFilter,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 0,
                        child: Text('Semua'),
                      ),
                      DropdownMenuItem(
                        value: 1,
                        child: Text('Belum selesai'),
                      ),
                      DropdownMenuItem(
                        value: 2,
                        child: Text('Selesai'),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _statusFilter = value ?? 0;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              0,
            ),
            child: DropdownButtonFormField<TaskPriority?>(
              isExpanded: true,
              initialValue: _priorityFilter,
              decoration: const InputDecoration(
                labelText: 'Prioritas',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<TaskPriority?>(
                  value: null,
                  child: Text('Semua prioritas'),
                ),
                ...TaskPriority.values.map(
                  (priority) => DropdownMenuItem<TaskPriority?>(
                    value: priority,
                    child: Text(_priorityLabel(priority)),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  _priorityFilter = value;
                });
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              0,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Deadline terdekat ditampilkan lebih dahulu.',
                style: AppTextStyles.caption,
              ),
            ),
          ),
          Expanded(
            child: buildTaskContent(),
          ),
        ],
      ),
    );
  }

  String _priorityLabel(TaskPriority priority) {
    return switch (priority) {
      TaskPriority.high => 'Tinggi',
      TaskPriority.medium => 'Sedang',
      TaskPriority.normal => 'Normal',
    };
  }
}
