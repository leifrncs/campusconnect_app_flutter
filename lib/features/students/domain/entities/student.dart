/// Pure domain entity representing a student record.
class Student {
  final int id;
  final String name;
  final String email;
  final String course;
  final int yearLevel;
  final String? studentNumber;
  final DateTime createdAt;

  const Student({
    required this.id,
    required this.name,
    required this.email,
    required this.course,
    required this.yearLevel,
    this.studentNumber,
    required this.createdAt,
  });

  Student copyWith({
    int? id,
    String? name,
    String? email,
    String? course,
    int? yearLevel,
    String? studentNumber,
    DateTime? createdAt,
  }) =>
      Student(
        id: id ?? this.id,
        name: name ?? this.name,
        email: email ?? this.email,
        course: course ?? this.course,
        yearLevel: yearLevel ?? this.yearLevel,
        studentNumber: studentNumber ?? this.studentNumber,
        createdAt: createdAt ?? this.createdAt,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Student &&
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
