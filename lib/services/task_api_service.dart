
import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/task.dart';
import 'auth_service.dart';
import 'task_api.dart';

class TaskApiService implements TaskApi {
  TaskApiService();

  static String get _endpoint => '${ApiConfig.baseUrl}/tasks';
  static String get _healthEndpoint => '${ApiConfig.baseUrl}/health';

  static Future<void> _ensureServerAvailable() async {
    final response = await _send(
      http
          .get(Uri.parse(_healthEndpoint), headers: const {
            'Accept': 'application/json',
          })
          .timeout(const Duration(seconds: 8)),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Tidak ada koneksi ke server. Perubahan tidak disimpan.',
      );
    }
  }

  static Future<http.Response> _send(Future<http.Response> request) async {
    try {
      return await request;
    } on TimeoutException {
      throw Exception(
        'Tidak ada koneksi ke server. Perubahan tidak disimpan.',
      );
    } on SocketException {
      throw Exception(
        'Tidak ada koneksi ke server. Perubahan tidak disimpan.',
      );
    } on http.ClientException {
      throw Exception(
        'Tidak ada koneksi ke server. Perubahan tidak disimpan.',
      );
    }
  }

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

  @override
  Future<List<Task>> fetchTasks() async {
    await _ensureServerAvailable();
    final response = await _send(
      http
          .get(
            Uri.parse(_endpoint),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 15)),
    );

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

  @override
  Future<Task> addTask(Task task) async {
    await _ensureServerAvailable();
    final response = await _send(
      http
          .post(
            Uri.parse(_endpoint),
            headers: await _headers(),
            body: jsonEncode(_taskPayload(task)),
          )
          .timeout(const Duration(seconds: 15)),
    );

    final body = _decodeResponse(response);

    return _parseTask(body);
  }

  // =====================================================
  // PUT TASK
  // =====================================================

  
  @override
  Future<void> updateTask(Task task) async {
    if (task.id <= 0) {
      throw Exception('ID tugas tidak valid.');
    }

    await _ensureServerAvailable();
    final response = await _send(
      http
          .put(
            Uri.parse('$_endpoint/${task.id}'),
            headers: await _headers(),
            body: jsonEncode(_taskPayload(task)),
          )
          .timeout(const Duration(seconds: 15)),
    );

    _decodeResponse(response);
  }


  // =====================================================
  // DELETE TASK
  // =====================================================

  @override
  Future<void> deleteTask(int id) async {
    if (id <= 0) {
      throw Exception('ID tugas tidak valid.');
    }

    await _ensureServerAvailable();
    final response = await _send(
      http
          .delete(
            Uri.parse('$_endpoint/$id'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 15)),
    );

    _decodeResponse(response);
  }
}
