import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/student_repository_impl.dart';
import '../../domain/entities/student.dart';
import '../../domain/repositories/student_repository.dart';
import '../../domain/usecases/create_student_usecase.dart';
import '../../domain/usecases/delete_student_usecase.dart';
import '../../domain/usecases/get_students_usecase.dart';
import '../../domain/usecases/update_student_usecase.dart';

// ── Repository provider ──────────────────────────────────────────────────────
final studentRepositoryProvider = Provider<StudentRepository>((ref) {
  return StudentRepositoryImpl();
});

// ── Use-case providers ───────────────────────────────────────────────────────
final getStudentsUseCaseProvider = Provider(
  (ref) => GetStudentsUseCase(ref.watch(studentRepositoryProvider)),
);

final createStudentUseCaseProvider = Provider(
  (ref) => CreateStudentUseCase(ref.watch(studentRepositoryProvider)),
);

final updateStudentUseCaseProvider = Provider(
  (ref) => UpdateStudentUseCase(ref.watch(studentRepositoryProvider)),
);

final deleteStudentUseCaseProvider = Provider(
  (ref) => DeleteStudentUseCase(ref.watch(studentRepositoryProvider)),
);

// ── Search query provider ────────────────────────────────────────────────────
final studentSearchProvider = StateProvider<String>((ref) => '');

// ── Single-student lookup + API fallback providers ───────────────────────────
final studentByIdProvider = Provider.autoDispose.family<Student?, int>((ref, id) {
  final students = ref.watch(studentListProvider).students;
  for (final s in students) {
    if (s.id == id) return s;
  }
  return null;
});

final studentDetailFallbackProvider =
    FutureProvider.autoDispose.family<Student, int>((ref, id) {
  return ref.watch(studentRepositoryProvider).getStudent(id);
});

// ── Student list state ───────────────────────────────────────────────────────
class StudentListState {
  final List<Student> students;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final int currentPage;
  final int lastPage;
  final int total;

  const StudentListState({
    this.students = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
  });

  bool get hasMore => currentPage < lastPage;

  StudentListState copyWith({
    List<Student>? students,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool clearError = false,
    int? currentPage,
    int? lastPage,
    int? total,
  }) =>
      StudentListState(
        students: students ?? this.students,
        isLoading: isLoading ?? this.isLoading,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        error: clearError ? null : (error ?? this.error),
        currentPage: currentPage ?? this.currentPage,
        lastPage: lastPage ?? this.lastPage,
        total: total ?? this.total,
      );
}

class StudentListNotifier extends AutoDisposeNotifier<StudentListState> {
  @override
  StudentListState build() {
    Future.microtask(() => fetchStudents());
    return const StudentListState(isLoading: true);
  }

  GetStudentsUseCase get _getStudents => ref.read(getStudentsUseCaseProvider);
  CreateStudentUseCase get _createStudent =>
      ref.read(createStudentUseCaseProvider);
  UpdateStudentUseCase get _updateStudent =>
      ref.read(updateStudentUseCaseProvider);
  DeleteStudentUseCase get _deleteStudent =>
      ref.read(deleteStudentUseCaseProvider);

  /// Fetches page 1 (or refreshes the list).
  Future<void> fetchStudents({String? search}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _getStudents(page: 1, search: search);
      state = state.copyWith(
        students: result.students,
        isLoading: false,
        clearError: true,
        currentPage: 1,
        lastPage: result.lastPage,
        total: result.total,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Appends the next page for infinite-scroll pagination.
  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore) return;
    final search = ref.read(studentSearchProvider);
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final result =
          await _getStudents(page: state.currentPage + 1, search: search);
      state = state.copyWith(
        students: [...state.students, ...result.students],
        isLoadingMore: false,
        currentPage: state.currentPage + 1,
        lastPage: result.lastPage,
        total: result.total,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    }
  }

  Future<void> createStudent(Map<String, dynamic> data) async {
    final student = await _createStudent(data);
    state = state.copyWith(
      students: [student, ...state.students],
      total: state.total + 1,
      clearError: true,
    );
  }

  Future<void> updateStudent(int id, Map<String, dynamic> data) async {
    final updated = await _updateStudent(id, data);
    state = state.copyWith(
      students: state.students
          .map((s) => s.id == id ? updated : s)
          .toList(),
      clearError: true,
    );
  }

  /// Optimistic delete — removes immediately from UI and restores on failure.
  Future<void> deleteStudent(int id) async {
    final prevStudents = state.students;
    final prevTotal = state.total;
    state = state.copyWith(
      students: state.students.where((s) => s.id != id).toList(),
      total: (state.total - 1).clamp(0, 999999),
      clearError: true,
    );
    try {
      await _deleteStudent(id);
    } catch (e) {
      state = state.copyWith(
        students: prevStudents,
        total: prevTotal,
        error: e.toString(),
      );
      rethrow;
    }
  }
}

final studentListProvider =
    AutoDisposeNotifierProvider<StudentListNotifier, StudentListState>(
  StudentListNotifier.new,
);
