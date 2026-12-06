import 'package:hive/hive.dart';

import '../../domain/entities/student.dart';

part 'student_model.g.dart';

/// Hive-persisted data model for student records.
@HiveType(typeId: 1)
class StudentModel extends HiveObject {
  @HiveField(0)
  final int id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String email;

  @HiveField(3)
  String course;

  @HiveField(4)
  int yearLevel;

  @HiveField(5)
  String? studentNumber;

  @HiveField(6)
  final DateTime createdAt;

  StudentModel({
    required this.id,
    required this.name,
    required this.email,
    required this.course,
    required this.yearLevel,
    this.studentNumber,
    required this.createdAt,
  });

  factory StudentModel.fromJson(Map<String, dynamic> json) => StudentModel(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        email: json['email'] as String,
        course: json['course'] as String,
        yearLevel: (json['year_level'] as num).toInt(),
        studentNumber: json['student_number'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'course': course,
        'year_level': yearLevel,
        'student_number': studentNumber,
        'created_at': createdAt.toIso8601String(),
      };

  Student toEntity() => Student(
        id: id,
        name: name,
        email: email,
        course: course,
        yearLevel: yearLevel,
        studentNumber: studentNumber,
        createdAt: createdAt,
      );

  factory StudentModel.fromEntity(Student s) => StudentModel(
        id: s.id,
        name: s.name,
        email: s.email,
        course: s.course,
        yearLevel: s.yearLevel,
        studentNumber: s.studentNumber,
        createdAt: s.createdAt,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          email == other.email &&
          course == other.course &&
          yearLevel == other.yearLevel &&
          studentNumber == other.studentNumber &&
          createdAt == other.createdAt;

  @override
  int get hashCode => Object.hash(
        id,
        name,
        email,
        course,
        yearLevel,
        studentNumber,
        createdAt,
      );
}
