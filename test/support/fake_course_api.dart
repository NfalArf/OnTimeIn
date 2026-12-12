
import 'package:nama_project/models/course.dart';
import 'package:nama_project/services/course_api.dart';

class FakeCourseApi implements CourseApi {
  FakeCourseApi({List<Course> initialCourses = const []})
      : _courses = List.of(initialCourses);

  final List<Course> _courses;

  @override
  Future<List<Course>> fetchCourses() async {
    return List.of(_courses);
  }

  @override
  Future<Course> addCourse(Course course) async {
    _courses.add(course);
    return course;
  }

  @override
  Future<void> updateCourse(Course course) async {
    final index = _courses.indexWhere((item) => item.id == course.id);

    if (index == -1) {
      throw StateError('Mata kuliah tidak ditemukan.');
    }

    _courses[index] = course;
  }

  @override
  Future<void> deleteCourse(String id) async {
    _courses.removeWhere((course) => course.id == id);
  }
}
