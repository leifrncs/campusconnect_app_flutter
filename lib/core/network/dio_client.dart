import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/api_constants.dart';
import '../errors/app_exception.dart';
import '../storage/token_storage.dart';

/// Shared Dio auth interceptor that injects the Bearer token and handles 401s.
class AuthInterceptor extends Interceptor {
  final VoidCallback? onUnauthorized;
  final bool skipLogin401Redirect;

  AuthInterceptor({
    this.onUnauthorized,
    this.skipLogin401Redirect = true,
  });

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await TokenStorage.readToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isLoginRequest = err.requestOptions.path.contains(ApiConstants.login);
    if (err.response?.statusCode == 401 &&
        (!skipLogin401Redirect || !isLoginRequest)) {
      await TokenStorage.deleteToken();
      onUnauthorized?.call();
    }
    handler.next(err);
  }
}

/// Singleton Dio client configured for Clean Architecture data sources.
class DioClient {
  DioClient._();
  static final DioClient _instance = DioClient._();
  factory DioClient() => _instance;

  /// Callback invoked when a 401 unauthorized response invalidates the session.
  static VoidCallback? onUnauthorized;

  late final Dio _dio = _buildDio();

  Dio get dio => _dio;

  Dio _buildDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      AuthInterceptor(onUnauthorized: () => onUnauthorized?.call()),
    );

    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(requestBody: true, responseBody: true),
      );
    }

    return dio;
  }

  /// Executes [request] and converts any [DioException] into an [AppException].
  Future<Response<T>> request<T>(Future<Response<T>> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw mapError(e);
    }
  }

  /// Maps a [DioException] to a typed [AppException].
  static AppException mapError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return const NetworkException(
          'Connection timed out. Check your network.',
        );
      case DioExceptionType.connectionError:
        return const NetworkException('No internet connection.');
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode ?? 0;
        final data = e.response?.data;
        final map = data is Map<String, dynamic> ? data : null;
        final msg = map?['message'] as String? ?? 'Server error';
        final rawErrors = map?['errors'];
        final errors = rawErrors is Map
            ? rawErrors.map((k, v) => MapEntry(k.toString(), v))
            : null;
        if (status >= 500) return ServerException(msg);
        return ClientException(msg, status, errors: errors);
      default:
        return UnknownException(e.message ?? 'An unexpected error occurred.');
    }
  }
}
