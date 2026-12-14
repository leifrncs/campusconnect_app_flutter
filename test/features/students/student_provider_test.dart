// test/features/students/student_provider_test.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_connect/core/errors/app_exception.dart';
import 'package:campus_connect/features/students/domain/entities/student.dart';
import 'package:campus_connect/features/students/domain/repositories/student_repository.dart';
import 'package:campus_connect/features/students/presentation/providers/student_provider.dart';

class FakeStudentRepository implements StudentRepository {
  List<Student> page1Students;
  List<Student> page2Students;
  int total;
  int lastPage;
  AppException? fetchError;
  AppException? deleteError;
  int? lastRequestedPage;
  String? lastSearchQuery;
  final List<int> deletedIds = [];

  FakeStudentRepository({
    List<Student>? page1Students,
    List<Student>? page2Students,
    this.total = 1,
    this.lastPage = 1,
  })  : page1Students = page1Students ?? [_sampleStudent],
        page2Students = page2Students ?? const [];

  static final Student _sampleStudent = Student(
    id: 1,
    name: 'Juan dela Cruz',
    email: 'juan@nemsu.edu.ph',
    course: 'BSCS',
    yearLevel: 2,
    studentNumber: '2024-00101',
    createdAt: DateTime(2025, 1, 10),
  );

  @override
  Future<({List<Student> students, int total, int lastPage})> getStudents({
    int page = 1,
    String? search,
  }) async {
    lastRequestedPage = page;
    lastSearchQuery = search;
    if (fetchError != null) throw fetchError!;

    final items = page == 1 ? page1Students : page2Students;
    final filtered = (search != null && search.isNotEmpty)
        ? items
            .where((s) => s.name.toLowerCase().contains(search.toLowerCase()))
            .toList()
        : items;

    return (
      students: filtered,
      total: (search != null && search.isNotEmpty) ? filtered.length : total,
      lastPage: lastPage,
    );
  }

  @override
  Future<Student> getStudent(int id) async {
    return page1Students.firstWhere((s) => s.id == id);
  }

  @override
  Future<Student> createStudent(Map<String, dynamic> data) async {
    return Student(
      id: 99,
      name: data['name'] as String,
      email: data['email'] as String,
      course: data['course'] as String,
      yearLevel: data['year_level'] as int,
      studentNumber: data['student_number'] as String?,
      createdAt: DateTime(2025, 2, 1),
    );
  }

  @override
  Future<Student> updateStudent(int id, Map<String, dynamic> data) async {
    return Student(
      id: id,
      name: data['name'] as String,
      email: data['email'] as String,
      course: data['course'] as String,
      yearLevel: data['year_level'] as int,
      studentNumber: data['student_number'] as String?,
      createdAt: DateTime(2025, 1, 10),
    );
  }

  @override
  Future<void> deleteStudent(int id) async {
    if (deleteError != null) throw deleteError!;
    deletedIds.add(id);
  }
}

void main() {
  late FakeStudentRepository fakeRepo;
  late ProviderContainer container;

  final student1 = Student(
    id: 1,
    name: 'Juan dela Cruz',
    email: 'juan@nemsu.edu.ph',
    course: 'BSCS',
    yearLevel: 2,
    studentNumber: '2024-00101',
    createdAt: DateTime(2025, 1, 10),
  );

  final student2 = Student(
    id: 2,
    name: 'Maria Santos',
    email: 'maria@nemsu.edu.ph',
    course: 'BSIT',
    yearLevel: 3,
    studentNumber: '2023-00202',
    createdAt: DateTime(2025, 1, 11),
  );

  ProviderContainer createContainer(FakeStudentRepository repo) {
    final c = ProviderContainer(
      overrides: [
        studentRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(studentListProvider, (_, __) {});
    addTearDown(sub.close);
    return c;
  }

  setUp(() {
    fakeRepo = FakeStudentRepository(
      page1Students: [student1],
      page2Students: [student2],
      total: 2,
      lastPage: 2,
    );
  });

  group('StudentListNotifier', () {
    test('auto-fetches page 1 on build and updates state', () async {
      container = createContainer(fakeRepo);
      expect(container.read(studentListProvider).isLoading, isTrue);

      await pumpEventQueue();

      final state = container.read(studentListProvider);
      expect(state.isLoading, isFalse);
      expect(state.students.length, 1);
      expect(state.students.first.name, 'Juan dela Cruz');
      expect(state.total, 2);
      expect(state.lastPage, 2);
      expect(state.hasMore, isTrue);
    });

    test('sets error message when fetchStudents fails', () async {
      fakeRepo.fetchError = const NetworkException('No internet connection.');
      container = createContainer(fakeRepo);

      await pumpEventQueue();

      final state = container.read(studentListProvider);
      expect(state.isLoading, isFalse);
      expect(state.students, isEmpty);
      expect(state.error, 'No internet connection.');
    });

    test('loadMore appends next page when hasMore is true', () async {
      container = createContainer(fakeRepo);
      await pumpEventQueue();

      await container.read(studentListProvider.notifier).loadMore();

      final state = container.read(studentListProvider);
      expect(state.currentPage, 2);
      expect(state.students.length, 2);
      expect(state.students.last.name, 'Maria Santos');
      expect(state.hasMore, isFalse);
    });

    test('createStudent prepends new student and increments total', () async {
      container = createContainer(fakeRepo);
      await pumpEventQueue();

      await container.read(studentListProvider.notifier).createStudent({
        'name': 'Pedro Reyes',
        'email': 'pedro@nemsu.edu.ph',
        'course': 'BSCS',
        'year_level': 4,
        'student_number': '2022-00303',
      });

      final state = container.read(studentListProvider);
      expect(state.students.length, 2);
      expect(state.students.first.name, 'Pedro Reyes');
      expect(state.total, 3);
    });

    test('updateStudent replaces matching student in state', () async {
      container = createContainer(fakeRepo);
      await pumpEventQueue();

      await container.read(studentListProvider.notifier).updateStudent(1, {
        'name': 'Juan Updated',
        'email': 'juan@nemsu.edu.ph',
        'course': 'BSIT',
        'year_level': 3,
        'student_number': '2024-00101',
      });

      final state = container.read(studentListProvider);
      expect(state.students.first.name, 'Juan Updated');
      expect(state.students.first.course, 'BSIT');
    });

    test('deleteStudent optimistically removes student on success', () async {
      container = createContainer(fakeRepo);
      await pumpEventQueue();

      await container.read(studentListProvider.notifier).deleteStudent(1);

      final state = container.read(studentListProvider);
      expect(state.students, isEmpty);
      expect(state.total, 1);
      expect(fakeRepo.deletedIds, [1]);
    });

    test('deleteStudent rolls back list on failure and rethrows', () async {
      fakeRepo.deleteError = const ServerException('Delete failed');
      container = createContainer(fakeRepo);
      await pumpEventQueue();

      await expectLater(
        () => container.read(studentListProvider.notifier).deleteStudent(1),
        throwsA(isA<ServerException>()),
      );

      final state = container.read(studentListProvider);
      expect(state.students.length, 1);
      expect(state.students.first.id, 1);
      expect(state.error, 'Delete failed');
    });
  });
}
