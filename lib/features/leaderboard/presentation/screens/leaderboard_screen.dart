import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_constants.dart';
import '../../../../shared/domain/entities/user_entity.dart';
import '../../../../shared/presentation/widgets/empty_state.dart';
import '../../../../shared/presentation/widgets/verified_badge.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/leaderboard_provider.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekly = ref.watch(leaderboardScopeProvider);
    final leaderboardAsync = ref.watch(leaderboardProvider);
    final currentUid = ref.watch(currentUserProvider).value?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('לוח המובילים')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('כל הזמנים'),
                  icon: Icon(Icons.emoji_events_outlined),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('השבוע'),
                  icon: Icon(Icons.local_fire_department_outlined),
                ),
              ],
              selected: {weekly},
              showSelectedIcon: false,
              onSelectionChanged: (sel) =>
                  ref.read(leaderboardScopeProvider.notifier).state = sel.first,
            ),
          ),
          Expanded(
            child: leaderboardAsync.when(
              loading: () => const LoadingState(),
              error: (_, _) => ErrorStateWidget(
                message: 'שגיאה בטעינת לוח המובילים',
                onRetry: () => ref.invalidate(leaderboardProvider),
              ),
              data: (users) {
                if (users.isEmpty) {
                  return const EmptyState(
                    icon: Icons.emoji_events,
                    title: 'אין עדיין מובילים',
                    subtitle: 'היו הראשונים לדווח ולצבור נקודות',
                  );
                }
                return _LeaderboardBody(users: users, currentUid: currentUid);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardBody extends StatelessWidget {
  final List<UserEntity> users;
  final String? currentUid;
  const _LeaderboardBody({required this.users, required this.currentUid});

  @override
  Widget build(BuildContext context) {
    final top3 = users.take(3).toList();
    final rest = users.length > 3 ? users.sublist(3) : <UserEntity>[];

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        _Podium(top3: top3, currentUid: currentUid),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 8),
          ...List.generate(rest.length, (i) {
            final user = rest[i];
            return _LeaderboardRow(
              rank: i + 4,
              user: user,
              highlighted: user.uid == currentUid,
            ).animate().fadeIn(
                  delay: (40 * i).ms,
                  duration: 220.ms,
                ).slideY(begin: 0.15, end: 0, curve: Curves.easeOut);
          }),
        ],
      ],
    );
  }
}

class _Podium extends StatelessWidget {
  final List<UserEntity> top3;
  final String? currentUid;
  const _Podium({required this.top3, required this.currentUid});

  UserEntity? _at(int i) => i < top3.length ? top3[i] : null;

  @override
  Widget build(BuildContext context) {
    final first = _at(0);
    final second = _at(1);
    final third = _at(2);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.gold.withValues(alpha: 0.10),
            AppColors.surface.withValues(alpha: 0.0),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: second == null
                ? const SizedBox.shrink()
                : _PodiumPlace(
                    user: second,
                    place: 2,
                    highlighted: second.uid == currentUid,
                  ),
          ),
          Expanded(
            child: first == null
                ? const SizedBox.shrink()
                : _PodiumPlace(
                    user: first,
                    place: 1,
                    highlighted: first.uid == currentUid,
                  ),
          ),
          Expanded(
            child: third == null
                ? const SizedBox.shrink()
                : _PodiumPlace(
                    user: third,
                    place: 3,
                    highlighted: third.uid == currentUid,
                  ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).scaleXY(begin: 0.96, end: 1, curve: Curves.easeOut);
  }
}

class _PodiumPlace extends StatelessWidget {
  final UserEntity user;
  final int place; // 1,2,3
  final bool highlighted;
  const _PodiumPlace({
    required this.user,
    required this.place,
    required this.highlighted,
  });

  Color get _placeColor {
    switch (place) {
      case 1:
        return AppColors.gold;
      case 2:
        return const Color(0xFFC0C0C0); // silver
      default:
        return const Color(0xFFCD7F32); // bronze
    }
  }

  double get _avatarSize => place == 1 ? 84 : 64;

  @override
  Widget build(BuildContext context) {
    final color = _placeColor;
    final initial = user.username.isNotEmpty ? user.username.characters.first : '?';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (place == 1)
          Icon(Icons.workspace_premium, color: color, size: 28)
        else
          const SizedBox(height: 28),
        const SizedBox(height: 6),
        Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: [
            Container(
              width: _avatarSize,
              height: _avatarSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.18),
                border: Border.all(color: color, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: place == 1 ? 0.45 : 0.25),
                    blurRadius: place == 1 ? 22 : 12,
                    spreadRadius: 1,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: TextStyle(
                  fontSize: _avatarSize * 0.4,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
            Positioned(
              bottom: -10,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  border: Border.all(color: AppColors.background, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$place',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.background,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                user.username,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: place == 1 ? 15 : 13,
                  fontWeight: FontWeight.w700,
                  color: highlighted ? AppColors.primaryLight : AppColors.textPrimary,
                ),
              ),
            ),
            if (user.isVerifiedReporter) ...[
              const SizedBox(width: 4),
              const VerifiedBadge(size: 14),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bolt, size: 14, color: color),
            const SizedBox(width: 2),
            Text(
              '${user.points}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  final int rank;
  final UserEntity user;
  final bool highlighted;
  const _LeaderboardRow({
    required this.rank,
    required this.user,
    required this.highlighted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.primary.withValues(alpha: 0.14)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted
              ? AppColors.primary.withValues(alpha: 0.55)
              : AppColors.divider,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$rank',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        user.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: highlighted
                              ? AppColors.primaryLight
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (user.isVerifiedReporter) ...[
                      const SizedBox(width: 4),
                      const VerifiedBadge(size: 14),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                RankBadge(
                  rank: AppConstants.rankForPoints(user.points),
                  points: user.points,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.bolt, size: 16, color: AppColors.gold),
              const SizedBox(width: 2),
              Text(
                '${user.points}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.gold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
