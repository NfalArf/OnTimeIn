import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class AuthException implements Exception {
  final int statusCode;
  final String message;

  AuthException({required this.statusCode, required this.message});

  @override
  String toString() => message;
}

class AuthService {
  static void _debug(String message) {
    if (kDebugMode) debugPrint('[AUTH DEBUG] $message');
  }

  // Penyimpanan token JWT secara aman.
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _tokenKey = 'auth_token';

  // Header standar untuk request JSON.
  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // =====================================================
  // REGISTER
  // =====================================================
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await http
        .post(
          Uri.parse(ApiConfig.registerUrl),
          headers: _headers,
          body: jsonEncode({
            'name': name,
            'email': email,
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 15));

    return _handleResponse(response);
  }

  // =====================================================
  // LOGIN
  // =====================================================
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await http
        .post(
          Uri.parse(ApiConfig.loginUrl),
          headers: _headers,
          body: jsonEncode({'email': email, 'password': password}),
        )
        .timeout(const Duration(seconds: 15));

    _debug('Login HTTP ${response.statusCode}');
    final result = _handleResponse(response);

    // Simpan JWT jika login berhasil.
    final data = result['data'];
    final token = data is Map<String, dynamic> ? data['token'] : null;

    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        token is String &&
        token.isNotEmpty) {
      await _storage.write(key: _tokenKey, value: token);
      final savedToken = await _storage.read(key: _tokenKey);
      _debug(
        'Token berhasil disimpan: ${savedToken != null && savedToken.isNotEmpty}',
      );
    } else {
      _debug('Respons login tidak berisi token yang valid');
    }

    return result;
  }

  // =====================================================
  // GET CURRENT USER
  // =====================================================
  static Future<Map<String, dynamic>> getMe() async {
    final token = await getToken();
    _debug(
      'Token tersedia untuk validasi sesi: ${token != null && token.isNotEmpty}',
    );

    if (token == null || token.isEmpty) {
      throw AuthException(
        statusCode: 401,
        message: 'Token autentikasi tidak ditemukan.',
      );
    }

    final response = await http
        .get(
          Uri.parse(ApiConfig.meUrl),
          headers: {..._headers, 'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    _debug('GET /auth/me HTTP ${response.statusCode}');
    if (response.statusCode == 401) {
      await logout();
      _debug('Token dihapus karena backend mengembalikan HTTP 401');

      throw AuthException(
        statusCode: 401,
        message: 'Sesi berakhir. Silakan login kembali.',
      );
    }

    return _handleResponse(response);
  }

  // =====================================================
  // UPDATE PROFILE
  // =====================================================
  static Future<void> updateName(String name) async {
    final token = await getToken();

    final response = await http
        .put(
          Uri.parse(ApiConfig.meUrl),
          headers: {..._headers, 'Authorization': 'Bearer $token'},
          body: jsonEncode({'name': name}),
        )
        .timeout(const Duration(seconds: 15));

    _handleResponse(response);
  }

  // =====================================================
  // GET SAVED TOKEN
  // =====================================================
  static Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  static Future<void> debugTokenStatus() async {
    final token = await getToken();
    _debug('Token tersimpan: ${token != null && token.isNotEmpty}');
  }

  // =====================================================
  // CHECK LOGIN STATUS
  // =====================================================
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // =====================================================
  // LOGOUT
  // =====================================================
  static Future<void> logout() async {
    await _storage.delete(key: _tokenKey);
  }

  // =====================================================
  // HANDLE API RESPONSE
  // =====================================================
  static Map<String, dynamic> _handleResponse(http.Response response) {
    final Map<String, dynamic> data;

    try {
      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Format respons API tidak valid.');
      }

      data = decoded;
    } on FormatException {
      throw Exception(
        'Respons backend tidak dapat dibaca. '
        'HTTP ${response.statusCode}.',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    throw Exception(data['message'] ?? 'Terjadi kesalahan pada server.');
  }
}