import 'package:esas_mobile/shared/domain/entities/user.dart';
import '../repositories/auth_repository.dart';

class WatchCurrentUser {
  final AuthRepository repository;
  const WatchCurrentUser(this.repository);

  Stream<User?> call() => repository.watchCurrentUser();
}
