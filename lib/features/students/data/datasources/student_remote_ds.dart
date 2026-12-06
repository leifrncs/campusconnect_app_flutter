import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../models/student_model.dart';

/// Remote data source calling Laravel `/students` REST endpoints via Dio.
class StudentRemoteDataSource {
  final DioClient _client;

  StudentRemoteDataSource({DioClient? client})
      : _client = client ?? DioClient();

  Future<Map<String, dynamic>> getStudents({
    int page = 1,
    String? search,
  }) async {
    final response = await _client.request(
      () => _client.dio.get(
        ApiConstants.students,
        queryParameters: {
          'page': page,
          'per_page': ApiConstants.defaultPerPage,
          if (search != null && search.isNotEmpty) 'search': search,
        },
      ),
    );

    final data = response.data as Map<String, dynamic>;
    final items = (data['data'] as List)
        .map((e) => StudentModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final meta = data['meta'] as Map<String, dynamic>?;
    final total = ((meta?['total'] ?? data['total'] ?? items.length) as num)
        .toInt();
    final lastPage =
        ((meta?['last_page'] ?? data['last_page'] ?? 1) as num).toInt();

    return {
      'students': items,
      'total': total,
      'last_page': lastPage,
    };
  }

  Future<StudentModel> getStudent(int id) async {
    final response = await _client.request(
      () => _client.dio.get(ApiConstants.student(id)),
    );
    final payload = response.data as Map<String, dynamic>;
    final json = (payload['data'] ?? payload) as Map<String, dynamic>;
    return StudentModel.fromJson(json);
  }

  Future<StudentModel> createStudent(Map<String, dynamic> data) async {
    final response = await _client.request(
      () => _client.dio.post(ApiConstants.students, data: data),
    );
    final payload = response.data as Map<String, dynamic>;
    final json = (payload['data'] ?? payload) as Map<String, dynamic>;
    return StudentModel.fromJson(json);
  }

  Future<StudentModel> updateStudent(int id, Map<String, dynamic> data) async {
    final response = await _client.request(
      () => _client.dio.put(ApiConstants.student(id), data: data),
    );
    final payload = response.data as Map<String, dynamic>;
    final json = (payload['data'] ?? payload) as Map<String, dynamic>;
    return StudentModel.fromJson(json);
  }

  Future<void> deleteStudent(int id) async {
    await _client.request(
      () => _client.dio.delete(ApiConstants.student(id)),
    );
  }
}
