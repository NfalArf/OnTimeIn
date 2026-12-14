import 'package:flutter_test/flutter_test.dart';
import 'package:nama_project/data/task_repository.dart';
import 'package:nama_project/models/task.dart';
import 'package:nama_project/services/task_api.dart';

class _FakeTaskApi implements TaskApi {
  List<Task> tasks = [];
  Task? addedTask;
  Task? updatedTask;
  int? deletedTaskId;

  @override
  Future<List<Task>> fetchTasks() async => List.of(tasks);

  @override
  Future<Task> addTask(Task task) async {
    addedTask = task;
    tasks.add(task);
    return task;
  }

  @override
  Future<void> updateTask(Task task) async {
    updatedTask = task;
  }

  @override
  Future<void> deleteTask(int id) async {
    deletedTaskId = id;
  }
}

void main() {
  final task = Task(
    id: 30001,
    courseId: 'course-1',
    title: 'Tugas backend',
    course: 'Pemrograman Mobile',
    deadline: DateTime(2026, 12, 20),
    priority: TaskPriority.high,
  );

  test('task repository fetches and delegates CRUD to the task API', () async {
    final api = _FakeTaskApi();
    api.tasks = [task];
    final repository = TaskRepository(taskApi: api);

    expect(await repository.fetchTasks(), [task]);

    await repository.addTask(task);
    expect(api.addedTask, same(task));

    await repository.updateTask(task);
    expect(api.updatedTask, same(task));

    await repository.deleteTask(task.id);
    expect(api.deletedTaskId, task.id);
  });

  test('simulateError does not fall back to local seed tasks', () async {
    final repository = TaskRepository(taskApi: _FakeTaskApi());

    await expectLater(
      repository.fetchTasks(simulateError: true),
      throwsA(isA<Exception>()),
    );
  });
}
