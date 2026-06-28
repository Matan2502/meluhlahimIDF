import 'package:fpdart/fpdart.dart';
import '../entities/user_entity.dart';
import '../../../core/error/failures.dart';

abstract class UserRepository {
  Stream<UserEntity?> watchUser(String uid);
  Stream<List<UserEntity>> watchAllUsers();
  Future<Either<Failure, UserEntity>> getUser(String uid);
  Future<Either<Failure, List<UserEntity>>> getLeaderboard({
    bool weekly = false,
    int limit = 50,
  });
  Future<Either<Failure, Unit>> updateUserAdmin(String uid, Map<String, dynamic> fields);
  Future<Either<Failure, Unit>> grantVerifiedBadge(String uid, String adminUid);
  Future<Either<Failure, Unit>> revokeVerifiedBadge(String uid, String adminUid);
  Future<Either<Failure, Unit>> recordDailyLogin(String uid);
}
