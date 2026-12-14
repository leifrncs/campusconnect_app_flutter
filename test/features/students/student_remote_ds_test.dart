// test/features/students/student_remote_ds_test.dart

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_connect/core/errors/app_exception.dart';
import 'package:campus_connect/core/network/dio_client.dart';
import 'package:campus_connect/features/students/data/datasources/student_remote_ds.dart';

class _StubAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  _StubAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      onFetch(options);

  @override
  void close({bool force = false}) {}
}

Dio _buildTestDio(_StubAdapter adapter) {
  final dio = Dio(BaseOptions(
    baseUrl: 'http://localhost/api',
    headers: {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
  ));
  dio.httpClientAdapter = adapter;
  dio.interceptors.add(
    InterceptorsWrapper(
      onError: (DioException e, handler) {
        return handler.next(e.copyWith(error: DioClient.mapError(e)));
      },
    ),
  );
  return dio;
}

void main() {
  group('StudentRemoteDataSource error mapping with Dio 5', () {
    test('throws NetworkException on connectionError', () async {
      final dio = _buildTestDio(_StubAdapter((options) async {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'Network unreachable',
        );
      }));
      final ds = StudentRemoteDataSource(dio: dio);

      await expectLater(
        () => ds.getStudents(page: 1),
        throwsA(isA<NetworkException>()),
      );
    });

    test('throws ClientException with 422 validation errors on duplicate email',
        () async {
      final payload = jsonEncode({
        'message': 'This email is already registered.',
        'errors': {
          'email': ['This email is already registered.'],
        },
      });
      final dio = _buildTestDio(_StubAdapter((options) async {
        return ResponseBody.fromString(
          payload,
          422,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      }));
      final ds = StudentRemoteDataSource(dio: dio);

      try {
        await ds.createStudent({
          'name': 'Juan',
          'email': 'juan@nemsu.edu.ph',
          'course': 'BSCS',
          'year_level': 2,
        });
        fail('Expected ClientException to be thrown');
      } on ClientException catch (e) {
        expect(e.statusCode, 422);
        expect(e.message, 'This email is already registered.');
        expect(e.errors?['email'], ['This email is already registered.']);
      }
    });
  });
}
