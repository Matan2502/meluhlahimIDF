import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../../../shared/domain/entities/user_entity.dart';

final leaderboardScopeProvider = StateProvider<bool>((_) => false); // false = all-time

final leaderboardProvider = FutureProvider<List<UserEntity>>((ref) async {
  final weekly = ref.watch(leaderboardScopeProvider);
  final result = await ref.watch(userRepositoryProvider).getLeaderboard(weekly: weekly);
  return result.fold((_) => <UserEntity>[], (list) => list);
});
