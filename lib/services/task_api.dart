import '../models/task.dart';

abstract interface class TaskApi {
  Future<List<Task>> fetchTasks();
  Future<Task> addTask(Task task);
  Future<void> updateTask(Task task);
  Future<void> deleteTask(int id);
}
