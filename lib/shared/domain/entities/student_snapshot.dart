import 'package:equatable/equatable.dart';

class StudentSnapshot extends Equatable {
  final String name;
  final String studentCode;

  const StudentSnapshot({required this.name,required this.studentCode});

  @override
  List<Object?> get props => [name];
}
