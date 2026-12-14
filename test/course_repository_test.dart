import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ontimein/data/app_data_repository.dart';
import 'package:ontimein/data/course_repository.dart';
import 'package:ontimein/models/course.dart';

import 'support/fake_course_api.dart';

void main() {
  test(
    'course repository adds, updates, returns immutable lists, and deletes',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'ontimein-courses-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final repository = CourseRepository(
        courseApi: FakeCourseApi(),
        dataRepository: AppDataRepository(
          storageFile: File(
            '${directory.path}${Platform.pathSeparator}data.json',
          ),
        ),
      );
      await repository.initialize();
      const course = Course(id: 'test-course', name: 'Kalkulus', semester: 2);

      await repository.addCourse(course);
      expect(repository.getCourses().last, course);

      final courses = repository.getCourses();
      expect(() => courses.add(course), throwsUnsupportedError);

      final updatedCourse = course.copyWith(name: 'Kalkulus Lanjut');
      await repository.updateCourse(updatedCourse);
      expect(
        repository
            .getCourses()
            .singleWhere((item) => item.id == course.id)
            .name,
        'Kalkulus Lanjut',
      );

      await repository.deleteCourse(course.id);
      expect(
        repository.getCourses().where((item) => item.id == course.id),
        isEmpty,
      );
    },
  );
}
