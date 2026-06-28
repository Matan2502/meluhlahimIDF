import 'package:fpdart/fpdart.dart';
import '../../domain/entities/user_entity.dart';
import '../../../core/error/failures.dart';

abstract class AuthRepository {
  Stream<UserEntity?> get authStateChanges;
  Future<Either<Failure, UserEntity>> register({
    required String username,
    required String email,
    required String password,
  });
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  });
  Future<Either<Failure, Unit>> logout();
  Future<Either<Failure, UserEntity>> getCurrentUser();
}
