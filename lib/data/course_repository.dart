
import '../models/course.dart';
import '../services/course_api.dart';
import '../services/course_api_service.dart';
import 'app_data_repository.dart';

class CourseRepository {
  CourseRepository({
    AppDataRepository? dataRepository,
    CourseApi? courseApi,
  }) : _dataRepository = dataRepository ?? AppDataRepository.instance,
       _courseApi = courseApi ?? CourseApiService();

  final AppDataRepository _dataRepository;
  final CourseApi _courseApi;

  List<Course> _courses = [];
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    await _dataRepository.initialize();

    final courses = await _courseApi.fetchCourses();

    _courses = courses;
    _isInitialized = true;
  }

  List<Course> getCourses() => List.unmodifiable(_courses);

  Future<void> addCourse(Course course) async {
    final createdCourse = await _courseApi.addCourse(course);

    _courses = [..._courses, createdCourse];
  }

  Future<void> updateCourse(Course updatedCourse) async {
    await _courseApi.updateCourse(updatedCourse);

    final index = _courses.indexWhere(
      (course) => course.id == updatedCourse.id,
    );

    if (index == -1) {
      throw StateError(
        'Mata kuliah ${updatedCourse.id} tidak ditemukan.',
      );
    }

    _courses[index] = updatedCourse;
  }

  Future<void> deleteCourse(String id) async {
    await _courseApi.deleteCourse(id);

    _courses = _courses.where((course) => course.id != id).toList();
  }
}
