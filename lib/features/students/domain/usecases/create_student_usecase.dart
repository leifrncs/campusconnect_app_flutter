import '../entities/student.dart';
import '../repositories/student_repository.dart';

/// Creates a new student record.
class CreateStudentUseCase {
  final StudentRepository _repo;
  const CreateStudentUseCase(this._repo);

  Future<Student> call(Map<String, dynamic> data) => _repo.createStudent(data);
}
