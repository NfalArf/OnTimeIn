import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart' show addTearDown;

import 'package:ontimein/data/app_data_repository.dart';
import 'package:ontimein/data/course_repository.dart';
import 'package:ontimein/data/task_repository.dart';
import 'package:ontimein/models/course.dart';
import 'package:ontimein/models/task.dart';
import 'package:ontimein/routes/app_routes.dart';
import 'package:ontimein/screens/home_screen.dart';
import 'package:ontimein/services/notification_service.dart';
import 'package:ontimein/services/task_api.dart';

import 'fake_course_api.dart';

class InMemoryAppData {
  InMemoryAppData._({List<Task>? initialTasks, List<Course>? initialCourses})
    : repository = _InMemoryAppDataRepository(
        initialTasks: initialTasks,
        initialCourses: initialCourses,
      );

  final AppDataRepository repository;

  static InMemoryAppData create({
    List<Task>? initialTasks,
    List<Course>? initialCourses,
  }) => InMemoryAppData._(
    initialTasks: initialTasks,
    initialCourses: initialCourses,
  );

  Future<void> dispose() async {}
}

InMemoryAppData createHomeAppData() {
  return InMemoryAppData.create(
    initialTasks: [
      Task(
        id: 1,
        title: 'Mobile Programming Assignment',
        course: 'Pemrograman Mobile',
        deadline: DateTime.now().add(const Duration(days: 3)),
        priority: TaskPriority.high,
      ),
    ],
    initialCourses: const [
      Course(id: 'mobile', name: 'Pemrograman Mobile', semester: 5),
    ],
  );
}

Widget buildHomeTestApp(
  InMemoryAppData appData, {
  required TaskReminderService reminderService,
}) {
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);

  final repository = appData.repository;
  return MaterialApp(
    home: HomeScreen(
      dataRepository: repository,
      reminderService: reminderService,
      taskRepository: TaskRepository(taskApi: _InMemoryTaskApi(repository)),
      courseRepository: CourseRepository(
        dataRepository: repository,
        courseApi: FakeCourseApi(initialCourses: repository.courses),
      ),
    ),
    onGenerateRoute: (settings) =>
        settings.name == AppRoutes.detail ||
            settings.name == AppRoutes.catatanForm
        ? AppRoutes.onGenerateRoute(settings)
        : null,
  );
}

class _InMemoryTaskApi implements TaskApi {
  const _InMemoryTaskApi(this._repository);

  final AppDataRepository _repository;

  @override
  Future<List<Task>> fetchTasks() => _repository.fetchTasks();

  @override
  Future<Task> addTask(Task task) => _repository.addTask(task);

  @override
  Future<void> updateTask(Task task) => _repository.updateTask(task);

  @override
  Future<void> deleteTask(int id) => _repository.deleteTask(id);
}

class _InMemoryAppDataRepository implements AppDataRepository {
  _InMemoryAppDataRepository({
    List<Task>? initialTasks,
    List<Course>? initialCourses,
  }) : _tasks = List.of(initialTasks ?? AppDataRepository.instance.tasks),
       _courses = List.of(initialCourses ?? AppDataRepository.instance.courses);

  final List<Task> _tasks;
  final List<Course> _courses;

  @override
  List<Task> get tasks => List.unmodifiable(_tasks);

  @override
  List<Course> get courses => List.unmodifiable(_courses);

  @override
  Future<void> initialize() async {}

  @override
  Future<List<Task>> fetchTasks() async => tasks;

  @override
  Future<Task> addTask(Task task) async {
    final id = task.id > 0
        ? task.id
        : (_tasks.isEmpty
              ? 1
              : _tasks.map((item) => item.id).reduce((a, b) => a > b ? a : b) +
                    1);
    final savedTask = task.copyWith(id: id);
    _tasks.add(savedTask);
    return savedTask;
  }

  @override
  Future<void> updateTask(Task updatedTask) async {
    final index = _tasks.indexWhere((task) => task.id == updatedTask.id);
    if (index == -1) {
      throw StateError('Tugas ${updatedTask.id} tidak ditemukan.');
    }
    _tasks[index] = updatedTask;
  }

  @override
  Future<void> deleteTask(int id) async {
    final index = _tasks.indexWhere((task) => task.id == id);
    if (index == -1) throw StateError('Tugas $id tidak ditemukan.');
    _tasks.removeAt(index);
  }

  @override
  Future<Task> applyTaskMetadata(Task task) async => task;

  @override
  Future<void> saveTaskMetadata(Task task) async {}

  @override
  Future<void> deleteTaskMetadata(int id) async {}

  @override
  Future<void> clearAllLocalData() async {
    _tasks.clear();
    _courses.clear();
  }

  @override
  Future<void> addCourse(Course course) async {
    if (_courses.any((item) => item.id == course.id)) {
      throw StateError('ID mata kuliah ${course.id} sudah digunakan.');
    }
    _courses.add(course);
  }

  @override
  Future<void> updateCourse(Course updatedCourse) async {
    final index = _courses.indexWhere(
      (course) => course.id == updatedCourse.id,
    );
    if (index == -1) {
      throw StateError('Mata kuliah ${updatedCourse.id} tidak ditemukan.');
    }

    final previousName = _courses[index].name;
    _courses[index] = updatedCourse;
    if (previousName != updatedCourse.name) {
      for (var taskIndex = 0; taskIndex < _tasks.length; taskIndex++) {
        if (_tasks[taskIndex].course == previousName) {
          _tasks[taskIndex] = _tasks[taskIndex].copyWith(
            course: updatedCourse.name,
          );
        }
      }
    }
  }

  @override
  Future<void> deleteCourse(String id) async {
    final index = _courses.indexWhere((course) => course.id == id);
    if (index == -1) throw StateError('Mata kuliah $id tidak ditemukan.');
    final courseName = _courses[index].name;
    if (_tasks.any((task) => task.course == courseName)) {
      throw StateError('Mata kuliah masih digunakan oleh tugas.');
    }
    _courses.removeAt(index);
  }
}
