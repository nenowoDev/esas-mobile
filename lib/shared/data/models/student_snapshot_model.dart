import '../../domain/entities/student_snapshot.dart';

class StudentSnapshotModel extends StudentSnapshot {
  const StudentSnapshotModel({
    required super.name,
    required super.studentCode,
  });

  factory StudentSnapshotModel.fromMap(Map<String, dynamic> map) {
    return StudentSnapshotModel(
      name: map['name'] as String,
      studentCode: map['studentCode'] as String,
    );
  }

  static Map<String, dynamic> toMap(StudentSnapshot snapshot) {
    return {
      'name': snapshot.name,
      'studentCode': snapshot.studentCode,
    };
  }
}
