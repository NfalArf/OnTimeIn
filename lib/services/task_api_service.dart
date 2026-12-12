
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/task.dart';
import 'auth_service.dart';

class TaskApiService {
  static String get _endpoint => '${ApiConfig.baseUrl}/tasks';

  // =====================================================
  // AUTHENTICATION HEADERS
  // =====================================================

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

  // =====================================================
  // TASK PAYLOAD
  // =====================================================

  static Map<String, dynamic> _taskPayload(Task task) {
    if (task.courseId == null || task.courseId!.isEmpty) {
      throw Exception(
        'ID mata kuliah tidak ditemukan. Pilih mata kuliah yang valid.',
      );
    }

    return {
      'title': task.title,
      'course_id': task.courseId,
      'deadline': task.deadline.toUtc().toIso8601String(),
      'priority': task.priority.name,
      'is_completed': task.isCompleted,
      'note': task.note,
    };
  }

  // =====================================================
  // DECODE API RESPONSE
  // =====================================================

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

  static Task _parseTask(Map<String, dynamic> response) {
    final data = response['data'];

    if (data is! Map) {
      throw Exception(
        'Data tugas dari server tidak ditemukan.',
      );
    }

    return Task.fromApiJson(
      Map<String, dynamic>.from(data),
    );
  }

  // =====================================================
  // GET TASKS
  // =====================================================

  static Future<List<Task>> fetchTasks() async {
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
        'Format data tugas dari server tidak valid.',
      );
    }

    return data.map((item) {
      return Task.fromApiJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  // =====================================================
  // POST TASK
  // =====================================================

  static Future<Task> addTask(Task task) async {
    final response = await http
        .post(
          Uri.parse(_endpoint),
          headers: await _headers(),
          body: jsonEncode(_taskPayload(task)),
        )
        .timeout(const Duration(seconds: 15));

    final body = _decodeResponse(response);

    return _parseTask(body);
  }

  // =====================================================
  // PUT TASK
  // =====================================================

  
  static Future<void> updateTask(Task task) async {
    if (task.id <= 0) {
      throw Exception('ID tugas tidak valid.');
    }

    final response = await http
        .put(
          Uri.parse('$_endpoint/${task.id}'),
          headers: await _headers(),
          body: jsonEncode(_taskPayload(task)),
        )
        .timeout(const Duration(seconds: 15));

    _decodeResponse(response);
  }


  // =====================================================
  // DELETE TASK
  // =====================================================

  static Future<void> deleteTask(int id) async {
    if (id <= 0) {
      throw Exception('ID tugas tidak valid.');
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
