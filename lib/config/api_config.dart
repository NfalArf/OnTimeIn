class ApiConfig {
  static const String baseUrl =
      'http://127.0.0.1:5000/api';

  static const String registerUrl = '$baseUrl/auth/register';
  static const String loginUrl = '$baseUrl/auth/login';
  static const String meUrl = '$baseUrl/auth/me';
}