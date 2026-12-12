
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/course.dart';
import 'auth_service.dart';
import 'course_api.dart';

class CourseApiService implements CourseApi {
  static String get _endpoint => '${ApiConfig.baseUrl}/courses';

  static Future<Map<String, String>> _headers() async {
    final token = await AuthService.getToken();

    if (token == null || token.isEmpty) {
      throw Exception(
        'Token autentikasi tidak ditemukan. Silakan login.',
      );
    }

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Map<String, dynamic> _decodeResponse(
    http.Response response,
  ) {
    final dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw Exception(
        'Respons server tidak valid. HTTP ${response.statusCode}.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Format respons server tidak valid.');
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        decoded['message'] ?? 'Terjadi kesalahan pada server.',
      );
    }

    return decoded;
  }

  @override
Future<List<Course>> fetchCourses() async {
    final response = await http
        .get(
          Uri.parse(_endpoint),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 15));

    final body = _decodeResponse(response);
    final data = body['data'];

    if (data is! List) {
      throw Exception(
        'Format data mata kuliah dari server tidak valid.',
      );
    }

    return data.map((item) {
      return Course.fromApiJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  @override
Future<Course> addCourse(Course course) async {
    final response = await http
        .post(
          Uri.parse(_endpoint),
          headers: await _headers(),
          body: jsonEncode({
            'name': course.name,
            'semester': course.semester,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final body = _decodeResponse(response);
    final data = body['data'];

    if (data is! Map) {
      throw Exception(
        'Data mata kuliah dari server tidak ditemukan.',
      );
    }

    return Course.fromApiJson(
      Map<String, dynamic>.from(data),
    );
  }

  @override
Future<void> updateCourse(Course course) async {
    final response = await http
        .put(
          Uri.parse('$_endpoint/${course.id}'),
          headers: await _headers(),
          body: jsonEncode({
            'name': course.name,
            'semester': course.semester,
          }),
        )
        .timeout(const Duration(seconds: 15));

    _decodeResponse(response);
  }

  @override
Future<void> deleteCourse(String id) async {
    if (id.isEmpty) {
      throw Exception('ID mata kuliah tidak valid.');
    }

    final response = await http
        .delete(
          Uri.parse('$_endpoint/$id'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 15));

    _decodeResponse(response);
  }
}
