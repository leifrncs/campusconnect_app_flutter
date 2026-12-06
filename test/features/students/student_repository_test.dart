import 'package:campusconnect_app/core/errors/app_exception.dart';
import 'package:campusconnect_app/features/students/data/datasources/student_local_ds.dart';
import 'package:campusconnect_app/features/students/data/datasources/student_remote_ds.dart';
import 'package:campusconnect_app/features/students/data/models/student_model.dart';
import 'package:campusconnect_app/features/students/data/repositories/student_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

@GenerateMocks([StudentRemoteDataSource, StudentLocalDataSource])
import 'student_repository_test.mocks.dart';

void main() {
  late MockStudentRemoteDataSource mockRemote;
  late MockStudentLocalDataSource mockLocal;
  late StudentRepositoryImpl repo;

  setUp(() {
    mockRemote = MockStudentRemoteDataSource();
    mockLocal = MockStudentLocalDataSource();
    repo = StudentRepositoryImpl(remote: mockRemote, local: mockLocal);
  });

  final fakeModel = StudentModel(
    id: 1,
    name: 'Juan dela Cruz',
    email: 'juan@nemsu.edu.ph',
    course: 'BSCS',
    yearLevel: 2,
    studentNumber: '2025-0001',
    createdAt: DateTime(2025, 1, 10),
  );

  group('getStudents', () {
    test('returns students from remote and caches them on page 1', () async {
      when(mockRemote.getStudents(page: 1, search: null)).thenAnswer(
        (_) async => {
          'students': [fakeModel],
          'total': 1,
          'last_page': 1,
        },
      );
      when(mockLocal.cacheStudents([fakeModel])).thenAnswer((_) async {});

      final result = await repo.getStudents();

      expect(result.students.length, 1);
      expect(result.students.first.name, 'Juan dela Cruz');
      expect(result.total, 1);
      expect(result.lastPage, 1);
      verify(mockLocal.cacheStudents([fakeModel])).called(1);
    });

    test('does not overwrite full cache when search filter is active', () async {
      when(mockRemote.getStudents(page: 1, search: 'Juan')).thenAnswer(
        (_) async => {
          'students': [fakeModel],
          'total': 1,
          'last_page': 1,
        },
      );

      final result = await repo.getStudents(page: 1, search: 'Juan');

      expect(result.students.length, 1);
      verifyNever(mockLocal.cacheStudents(any));
    });

    test('returns cached students when network fails on page 1', () async {
      when(mockRemote.getStudents(page: 1, search: null))
          .thenThrow(const NetworkException('No internet'));
      when(mockLocal.getCachedStudents()).thenAnswer((_) async => [fakeModel]);

      final result = await repo.getStudents();

      expect(result.students.length, 1);
      expect(result.students.first.name, 'Juan dela Cruz');
      expect(result.lastPage, 1);
    });

    test('rethrows NetworkException when cache is also empty', () async {
      when(mockRemote.getStudents(page: 1, search: null))
          .thenThrow(const NetworkException('No internet'));
      when(mockLocal.getCachedStudents()).thenAnswer((_) async => []);

      expect(() => repo.getStudents(), throwsA(isA<NetworkException>()));
    });

    test('rethrows NetworkException on page > 1 without serving cache', () async {
      when(mockRemote.getStudents(page: 2, search: null))
          .thenThrow(const NetworkException('No internet'));

      expect(
        () => repo.getStudents(page: 2),
        throwsA(isA<NetworkException>()),
      );
      verifyNever(mockLocal.getCachedStudents());
    });
  });

  group('mutations and single get', () {
    test('getStudent fetches remote and caches individual student', () async {
      when(mockRemote.getStudent(1)).thenAnswer((_) async => fakeModel);
      when(mockLocal.putStudent(fakeModel)).thenAnswer((_) async {});

      final student = await repo.getStudent(1);

      expect(student.id, 1);
      expect(student.email, 'juan@nemsu.edu.ph');
      verify(mockLocal.putStudent(fakeModel)).called(1);
    });

    test('createStudent creates remotely and puts in cache', () async {
      final payload = {
        'name': 'Juan dela Cruz',
        'email': 'juan@nemsu.edu.ph',
        'course': 'BSCS',
        'year_level': 2,
      };
      when(mockRemote.createStudent(payload))
          .thenAnswer((_) async => fakeModel);
      when(mockLocal.putStudent(fakeModel)).thenAnswer((_) async {});

      final created = await repo.createStudent(payload);

      expect(created.name, 'Juan dela Cruz');
      verify(mockLocal.putStudent(fakeModel)).called(1);
    });

    test('updateStudent updates remotely and puts in cache', () async {
      final payload = {'course': 'BSIT'};
      final updatedModel = StudentModel(
        id: 1,
        name: 'Juan dela Cruz',
        email: 'juan@nemsu.edu.ph',
        course: 'BSIT',
        yearLevel: 2,
        studentNumber: '2025-0001',
        createdAt: DateTime(2025, 1, 10),
      );
      when(mockRemote.updateStudent(1, payload))
          .thenAnswer((_) async => updatedModel);
      when(mockLocal.putStudent(updatedModel)).thenAnswer((_) async {});

      final updated = await repo.updateStudent(1, payload);

      expect(updated.course, 'BSIT');
      verify(mockLocal.putStudent(updatedModel)).called(1);
    });

    test('deleteStudent calls remote delete and removes from local cache',
        () async {
      when(mockRemote.deleteStudent(1)).thenAnswer((_) async {});
      when(mockLocal.removeStudent(1)).thenAnswer((_) async {});

      await repo.deleteStudent(1);

      verify(mockRemote.deleteStudent(1)).called(1);
      verify(mockLocal.removeStudent(1)).called(1);
    });
  });
}
