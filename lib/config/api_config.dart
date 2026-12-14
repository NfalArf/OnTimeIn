class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://on-time-in-api.vercel.app/api',
);

  static const String registerUrl = '$baseUrl/auth/register';
  static const String loginUrl = '$baseUrl/auth/login';
  static const String meUrl = '$baseUrl/auth/me';
  static const String mePhotoUrl = '$baseUrl/auth/me/photo';
}
