import 'package:campusconnect_app/core/errors/app_exception.dart';
import 'package:campusconnect_app/features/students/domain/entities/student.dart';
import 'package:campusconnect_app/features/students/domain/repositories/student_repository.dart';
import 'package:campusconnect_app/features/students/presentation/providers/student_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

@GenerateMocks([StudentRepository])
import 'student_provider_test.mocks.dart';

void main() {
  late MockStudentRepository mockRepo;
  late ProviderContainer container;

  final student1 = Student(
    id: 1,
    name: 'Juan dela Cruz',
    email: 'juan@nemsu.edu.ph',
    course: 'BSCS',
    yearLevel: 2,
    studentNumber: '2025-0001',
    createdAt: DateTime(2025, 1, 10),
  );

  final student2 = Student(
    id: 2,
    name: 'Maria Santos',
    email: 'maria@nemsu.edu.ph',
    course: 'BSIT',
    yearLevel: 3,
    studentNumber: '2025-0002',
    createdAt: DateTime(2025, 1, 11),
  );

  setUp(() {
    mockRepo = MockStudentRepository();
    container = ProviderContainer(
      overrides: [
        studentRepositoryProvider.overrideWithValue(mockRepo),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('initial build auto-fetches page 1 and populates state', () async {
    when(mockRepo.getStudents(page: 1, search: null)).thenAnswer(
      (_) async => (students: [student1], total: 2, lastPage: 2),
    );

    // Keep AutoDisposeNotifier alive for the test.
    final sub = container.listen(studentListProvider, (_, _) {});
    addTearDown(sub.close);

    // Wait for the microtask fetch triggered by build() to complete.
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    final state = container.read(studentListProvider);
    expect(state.isLoading, false);
    expect(state.students, [student1]);
    expect(state.total, 2);
    expect(state.currentPage, 1);
    expect(state.lastPage, 2);
    expect(state.hasMore, true);
  });

  test('loadMore appends next page and updates pagination state', () async {
    when(mockRepo.getStudents(page: 1, search: null)).thenAnswer(
      (_) async => (students: [student1], total: 2, lastPage: 2),
    );
    when(mockRepo.getStudents(page: 2, search: '')).thenAnswer(
      (_) async => (students: [student2], total: 2, lastPage: 2),
    );

    final sub = container.listen(studentListProvider, (_, _) {});
    addTearDown(sub.close);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    await container.read(studentListProvider.notifier).loadMore();

    final state = container.read(studentListProvider);
    expect(state.students, [student1, student2]);
    expect(state.currentPage, 2);
    expect(state.hasMore, false);
    expect(state.isLoadingMore, false);
  });

  test('createStudent prepends student and increments total', () async {
    when(mockRepo.getStudents(page: 1, search: null)).thenAnswer(
      (_) async => (students: [student1], total: 1, lastPage: 1),
    );
    final payload = {
      'name': 'Maria Santos',
      'email': 'maria@nemsu.edu.ph',
      'course': 'BSIT',
      'year_level': 3,
    };
    when(mockRepo.createStudent(payload)).thenAnswer((_) async => student2);

    final sub = container.listen(studentListProvider, (_, _) {});
    addTearDown(sub.close);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    await container.read(studentListProvider.notifier).createStudent(payload);

    final state = container.read(studentListProvider);
    expect(state.students, [student2, student1]);
    expect(state.total, 2);
  });

  test('updateStudent replaces matching student in list', () async {
    when(mockRepo.getStudents(page: 1, search: null)).thenAnswer(
      (_) async => (students: [student1], total: 1, lastPage: 1),
    );
    final updated = student1.copyWith(course: 'BSIS', yearLevel: 4);
    final payload = {'course': 'BSIS', 'year_level': 4};
    when(mockRepo.updateStudent(1, payload)).thenAnswer((_) async => updated);

    final sub = container.listen(studentListProvider, (_, _) {});
    addTearDown(sub.close);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    await container.read(studentListProvider.notifier).updateStudent(1, payload);

    final state = container.read(studentListProvider);
    expect(state.students.first.course, 'BSIS');
    expect(state.students.first.yearLevel, 4);
  });

  test('deleteStudent removes optimistically and rolls back on failure',
      () async {
    when(mockRepo.getStudents(page: 1, search: null)).thenAnswer(
      (_) async => (students: [student1], total: 5, lastPage: 2),
    );
    when(mockRepo.deleteStudent(1))
        .thenThrow(const ServerException('Server error'));

    final sub = container.listen(studentListProvider, (_, _) {});
    addTearDown(sub.close);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    await expectLater(
      container.read(studentListProvider.notifier).deleteStudent(1),
      throwsA(isA<ServerException>()),
    );

    final state = container.read(studentListProvider);
    expect(state.students, [student1]);
    expect(state.total, 5);
    expect(state.error, 'Server error');
  });
}
