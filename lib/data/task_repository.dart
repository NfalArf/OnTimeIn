import '../models/task.dart';
import '../services/task_api.dart';
import '../services/task_api_service.dart';

class TaskRepository {
  TaskRepository({TaskApi? taskApi})
    : _taskApi = taskApi ?? TaskApiService();

  final TaskApi _taskApi;

  Future<List<Task>> fetchTasks({bool simulateError = false}) async {
    if (simulateError) {
      throw Exception('Gagal memuat data tugas.');
    }
    return _taskApi.fetchTasks();
  }

  Future<Task> addTask(Task task) => _taskApi.addTask(task);

  Future<void> updateTask(Task task) => _taskApi.updateTask(task);

  Future<void> deleteTask(int id) => _taskApi.deleteTask(id);
}
