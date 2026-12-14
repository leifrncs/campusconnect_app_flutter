// lib/core/constants/api_constants.dart

import 'package:flutter/foundation.dart';

class ApiConstants {
  ApiConstants._();

  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _envBaseUrl = String.fromEnvironment('BASE_URL');

  // ── Override via --dart-define=API_BASE_URL=... or --dart-define=BASE_URL=... on a real device ──
  static String get baseUrl {
    if (_envApiBaseUrl.isNotEmpty) return _envApiBaseUrl;
    if (_envBaseUrl.isNotEmpty) {
      final clean = _envBaseUrl.endsWith('/')
          ? _envBaseUrl.substring(0, _envBaseUrl.length - 1)
          : _envBaseUrl;
      if (clean.endsWith('/v1')) {
        return clean.substring(0, clean.length - 3);
      }
      return clean;
    }
    return (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
        ? 'http://10.0.2.2/api'
        : 'http://localhost/api';
  }

  // Student endpoints
  static const String students = '/students';
  static String student(int id) => '/students/$id';

  // Auth endpoints (from Module 14)
  static const String login = '/v1/auth/login';
  static const String logout = '/v1/auth/logout';
  static const String me = '/v1/auth/me';

  // Pagination
  static const int defaultPerPage = 10;
}
