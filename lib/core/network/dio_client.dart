// lib/core/network/dio_client.dart

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart' show navigatorKey;
import '../constants/api_constants.dart';
import '../errors/app_exception.dart';

class DioClient {
  DioClient._();
  static final DioClient _instance = DioClient._();
  factory DioClient() => _instance;

  static const _storage = FlutterSecureStorage();
  late final Dio _dio = _buildDio();

  Dio get dio => _dio;

  Dio _buildDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    // ── Auth interceptor: inject Bearer token on every request ──
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          String? token;
          try {
            token = await _storage.read(key: 'auth_token');
          } catch (_) {}
          if (token == null) {
            try {
              final prefs = await SharedPreferences.getInstance();
              token = prefs.getString('auth_token');
            } catch (_) {}
          }
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) async {
          if (e.response?.statusCode == 401) {
            try {
              await _storage.delete(key: 'auth_token');
            } catch (_) {}
            try {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('auth_token');
            } catch (_) {}
            final ctx = navigatorKey.currentContext;
            if (ctx != null && ctx.mounted) {
              GoRouter.of(ctx).go('/login');
            }
          }
          return handler.next(e.copyWith(error: mapError(e)));
        },
      ),
    );

    // ── Log interceptor (disable in production) ──
    dio.interceptors.add(
      LogInterceptor(requestBody: true, responseBody: true),
    );

    return dio;
  }

  /// Maps DioException -> typed AppException
  static AppException mapError(DioException e) {
    if (e.error is AppException) return e.error as AppException;

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return const NetworkException('Connection timed out. Check your network.');
      case DioExceptionType.connectionError:
        return const NetworkException('No internet connection.');
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode ?? 0;
        final data = e.response?.data;
        final msg = (data is Map<String, dynamic> ? data['message'] as String? : null) ?? 'Server error';
        final errors = data is Map<String, dynamic> ? data['errors'] as Map<String, dynamic>? : null;
        if (status >= 500) return ServerException(msg);
        return ClientException(msg, status, errors: errors);
      default:
        return UnknownException(e.message ?? 'An unexpected error occurred.');
    }
  }
}
