import '../entities/student.dart';
import '../repositories/student_repository.dart';

/// Fetches a paginated, optionally filtered list of students.
class GetStudentsUseCase {
  final StudentRepository _repo;
  const GetStudentsUseCase(this._repo);

  Future<({List<Student> students, int total, int lastPage})> call({
    int page = 1,
    String? search,
  }) =>
      _repo.getStudents(page: page, search: search);
}
