import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fpdart/fpdart.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/user_repository.dart';
import '../models/user_model.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/app_constants.dart';

class UserRepositoryImpl implements UserRepository {
  final FirebaseFirestore _db;
  UserRepositoryImpl(this._db);

  CollectionReference get _users => _db.collection(AppConstants.colUsers);

  @override
  Stream<UserEntity?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map(
          (d) => d.exists ? UserModel.fromFirestore(d) : null,
        );
  }

  @override
  Stream<List<UserEntity>> watchAllUsers() {
    return _users.orderBy('points', descending: true).snapshots().map(
          (s) => s.docs.map((d) => UserModel.fromFirestore(d)).toList(),
        );
  }

  @override
  Future<Either<Failure, Unit>> updateUserAdmin(
      String uid, Map<String, dynamic> fields) async {
    try {
      await _users.doc(uid).set(fields, SetOptions(merge: true));
      return right(unit);
    } catch (e) {
      return left(ServerFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> getUser(String uid) async {
    try {
      final doc = await _users.doc(uid).get();
      if (!doc.exists) return left(const NotFoundFailure('משתמש לא נמצא'));
      return right(UserModel.fromFirestore(doc));
    } catch (e) {
      return left(ServerFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, List<UserEntity>>> getLeaderboard({
    bool weekly = false,
    int limit = 50,
  }) async {
    try {
      // Weekly board is computed server-side into `points` mirror; for the MVP
      // we rank by lifetime points. (weekly flag reserved for weeklyPoints field.)
      final field = weekly ? 'weeklyPoints' : 'points';
      Query q = _users.orderBy(field, descending: true).limit(limit);
      final snap = await q.get();
      return right(snap.docs.map((d) => UserModel.fromFirestore(d)).toList());
    } catch (e) {
      // Fallback to lifetime points if weeklyPoints index/field is missing.
      try {
        final snap = await _users.orderBy('points', descending: true).limit(limit).get();
        return right(snap.docs.map((d) => UserModel.fromFirestore(d)).toList());
      } catch (e2) {
        return left(ServerFailure('$e2'));
      }
    }
  }

  @override
  Future<Either<Failure, Unit>> grantVerifiedBadge(String uid, String adminUid) async {
    try {
      await _users.doc(uid).set({
        'isVerifiedReporter': true,
        'verifiedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return right(unit);
    } catch (e) {
      return left(ServerFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> revokeVerifiedBadge(String uid, String adminUid) async {
    try {
      await _users.doc(uid).set({
        'isVerifiedReporter': false,
        'verifiedAt': null,
      }, SetOptions(merge: true));
      return right(unit);
    } catch (e) {
      return left(ServerFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> recordDailyLogin(String uid) async {
    try {
      await _users.doc(uid).update({'lastActiveAt': FieldValue.serverTimestamp()});
      return right(unit);
    } catch (e) {
      return left(ServerFailure('$e'));
    }
  }
}
