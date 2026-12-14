// lib/features/students/data/datasources/student_remote_ds.dart

import 'package:dio/dio.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../models/student_model.dart';

class StudentRemoteDataSource {
  final Dio _dio;

  StudentRemoteDataSource({Dio? dio}) : _dio = dio ?? DioClient().dio;

  Future<T> _guard<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } on DioException catch (e) {
      if (e.error is AppException) throw e.error as AppException;
      throw DioClient.mapError(e);
    }
  }

  Future<Map<String, dynamic>> getStudents({int page = 1, String? search}) =>
      _guard(() async {
        final response = await _dio.get(
          ApiConstants.students,
          queryParameters: {
            'page': page,
            'per_page': ApiConstants.defaultPerPage,
            if (search != null && search.isNotEmpty) 'search': search,
          },
        );

        final data = response.data as Map<String, dynamic>;
        final meta = data['meta'] as Map<String, dynamic>?;
        final items = (data['data'] as List)
            .map((e) => StudentModel.fromJson(e as Map<String, dynamic>))
            .toList();

        return {
          'students': items,
          'total': (data['total'] ?? meta?['total']) as int,
          'last_page': (data['last_page'] ?? meta?['last_page']) as int,
        };
      });

  Future<StudentModel> getStudent(int id) => _guard(() async {
        final response = await _dio.get(ApiConstants.student(id));
        final body = response.data as Map<String, dynamic>;
        final json = (body['data'] is Map<String, dynamic>)
            ? body['data'] as Map<String, dynamic>
            : body;
        return StudentModel.fromJson(json);
      });

  Future<StudentModel> createStudent(Map<String, dynamic> data) =>
      _guard(() async {
        final response = await _dio.post(ApiConstants.students, data: data);
        return StudentModel.fromJson(
            response.data['data'] as Map<String, dynamic>);
      });

  Future<StudentModel> updateStudent(int id, Map<String, dynamic> data) =>
      _guard(() async {
        final response = await _dio.put(ApiConstants.student(id), data: data);
        return StudentModel.fromJson(
            response.data['data'] as Map<String, dynamic>);
      });

  Future<void> deleteStudent(int id) => _guard(() async {
        await _dio.delete(ApiConstants.student(id));
      });
}
