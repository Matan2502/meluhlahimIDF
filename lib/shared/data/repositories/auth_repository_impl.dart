import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/user_model.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/app_constants.dart';

class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  AuthRepositoryImpl(this._auth, this._db);

  CollectionReference get _users => _db.collection(AppConstants.colUsers);

  @override
  Stream<UserEntity?> get authStateChanges async* {
    await for (final user in _auth.authStateChanges()) {
      if (user == null) {
        yield null;
      } else {
        final doc = await _users.doc(user.uid).get();
        yield doc.exists ? UserModel.fromFirestore(doc) : null;
      }
    }
  }

  @override
  Future<Either<Failure, UserEntity>> register({
    required String username,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user!.uid;
      final model = UserModel.newUser(uid: uid, username: username.trim(), email: email.trim());
      await _users.doc(uid).set(model.toFirestore());
      await cred.user!.updateDisplayName(username.trim());
      return right(model);
    } on FirebaseAuthException catch (e) {
      return left(AuthFailure(_mapAuthError(e.code)));
    } catch (e) {
      return left(ServerFailure('שגיאה ברישום: $e'));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final doc = await _users.doc(cred.user!.uid).get();
      if (!doc.exists) {
        return left(const NotFoundFailure('פרופיל המשתמש לא נמצא'));
      }
      return right(UserModel.fromFirestore(doc));
    } on FirebaseAuthException catch (e) {
      return left(AuthFailure(_mapAuthError(e.code)));
    } catch (e) {
      return left(ServerFailure('שגיאה בהתחברות: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> logout() async {
    try {
      await _auth.signOut();
      return right(unit);
    } catch (e) {
      return left(ServerFailure('שגיאה בהתנתקות: $e'));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> getCurrentUser() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return left(const AuthFailure('לא מחובר'));
      final doc = await _users.doc(user.uid).get();
      if (!doc.exists) return left(const NotFoundFailure('פרופיל לא נמצא'));
      return right(UserModel.fromFirestore(doc));
    } catch (e) {
      return left(ServerFailure('$e'));
    }
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'כתובת אימייל לא תקינה';
      case 'user-disabled':
        return 'המשתמש חסום';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'אימייל או סיסמה שגויים';
      case 'email-already-in-use':
        return 'האימייל כבר רשום במערכת';
      case 'weak-password':
        return 'הסיסמה חלשה מדי';
      case 'network-request-failed':
        return 'אין חיבור לרשת';
      default:
        return 'שגיאת אימות ($code)';
    }
  }
}
