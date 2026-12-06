import '../../config.dart';

/// Centralized API endpoints and pagination defaults.
class ApiConstants {
  ApiConstants._();

  static String get baseUrl => AppConfig.baseUrl;

  // Student endpoints (under /api/v1)
  static const String students = '/students';
  static String student(int id) => '/students/$id';

  // Auth endpoints (Module 14)
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String profile = '/auth/profile';

  // Pagination
  static const int defaultPerPage = 10;
}
