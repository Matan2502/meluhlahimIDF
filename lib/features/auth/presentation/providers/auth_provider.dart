import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../../../shared/domain/entities/user_entity.dart';

/// Raw Firebase auth state (null = signed out). Synchronous + no Firestore
/// fetch, so it can't lag the router's redirect.
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

/// Live profile doc for the signed-in user (points/rank update in real time).
final currentUserProvider = StreamProvider<UserEntity?>((ref) {
  final authUser = ref.watch(authStateProvider).valueOrNull;
  if (authUser == null) return Stream.value(null);
  return ref.watch(userRepositoryProvider).watchUser(authUser.uid);
});

enum AuthStatus { idle, loading, success, error }

class AuthControllerState {
  final AuthStatus status;
  final String? errorMessage;
  const AuthControllerState({this.status = AuthStatus.idle, this.errorMessage});

  AuthControllerState copyWith({AuthStatus? status, String? errorMessage}) =>
      AuthControllerState(
        status: status ?? this.status,
        errorMessage: errorMessage,
      );
}

class AuthController extends StateNotifier<AuthControllerState> {
  final Ref _ref;
  AuthController(this._ref) : super(const AuthControllerState());

  Future<bool> register({
    required String username,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    final result = await _ref.read(authRepositoryProvider).register(
          username: username,
          email: email,
          password: password,
        );
    return result.match(
      (f) {
        state = state.copyWith(status: AuthStatus.error, errorMessage: f.message);
        return false;
      },
      (_) {
        state = state.copyWith(status: AuthStatus.success);
        return true;
      },
    );
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    final result = await _ref.read(authRepositoryProvider).login(
          email: email,
          password: password,
        );
    return result.match(
      (f) {
        state = state.copyWith(status: AuthStatus.error, errorMessage: f.message);
        return false;
      },
      (_) {
        state = state.copyWith(status: AuthStatus.success);
        return true;
      },
    );
  }

  Future<void> logout() async {
    await _ref.read(authRepositoryProvider).logout();
    state = const AuthControllerState();
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthControllerState>(
  (ref) => AuthController(ref),
);
