import '../repositories/student_repository.dart';

/// Deletes a student record by [id].
class DeleteStudentUseCase {
  final StudentRepository _repo;
  const DeleteStudentUseCase(this._repo);

  Future<void> call(int id) => _repo.deleteStudent(id);
}
