import '../../domain/entities/parent_snapshot.dart';

class ParentSnapshotModel extends ParentSnapshot {
  const ParentSnapshotModel({required super.name});

  factory ParentSnapshotModel.fromMap(Map<String, dynamic> map) {
    return ParentSnapshotModel(name: map['name'] as String);
  }

  static Map<String, dynamic> toMap(ParentSnapshot snapshot) {
    return {'name': snapshot.name};
  }
}
