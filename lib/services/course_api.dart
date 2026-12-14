
import '../models/course.dart';

abstract class CourseApi {
  Future<List<Course>> fetchCourses();

  Future<Course> addCourse(Course course);

  Future<void> updateCourse(Course course);

  Future<void> deleteCourse(String id);
}
