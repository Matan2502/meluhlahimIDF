import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_constants.dart';
import '../../../../shared/domain/entities/user_entity.dart';
import '../../../../shared/presentation/widgets/empty_state.dart';
import '../../../../shared/presentation/widgets/verified_badge.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/di/providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('הפרופיל שלי')),
      body: userAsync.when(
        loading: () => const LoadingState(),
        error: (e, _) => const ErrorStateWidget(message: 'שגיאה בטעינת הפרופיל'),
        data: (user) {
          if (user == null) {
            return const EmptyState(
              icon: Icons.person_off_outlined,
              title: 'לא מחובר',
              subtitle: 'התחבר כדי לראות את הפרופיל שלך',
            );
          }
          return _ProfileBody(user: user);
        },
      ),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  final UserEntity user;
  const _ProfileBody({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdminAsync = ref.watch(isAdminProvider(user.uid));
    final isAdmin = isAdminAsync.value == true;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Header(user: user)
            .animate()
            .fadeIn(duration: 300.ms)
            .slideY(begin: 0.1, end: 0),
        const SizedBox(height: 20),
        _StatsRow(user: user)
            .animate()
            .fadeIn(delay: 100.ms, duration: 300.ms),
        const SizedBox(height: 20),
        _RankProgress(points: user.points)
            .animate()
            .fadeIn(delay: 150.ms, duration: 300.ms),
        const SizedBox(height: 24),
        _MenuTile(
          icon: Icons.notifications_outlined,
          label: 'הבסיסים שלי',
          onTap: () => context.push(AppRoutes.subscriptions),
        ),
        if (isAdmin)
          _MenuTile(
            icon: Icons.admin_panel_settings_outlined,
            label: 'ניהול',
            onTap: () => context.push(AppRoutes.admin),
          ),
        const SizedBox(height: 8),
        _MenuTile(
          icon: Icons.logout,
          label: 'התנתק',
          isDestructive: true,
          onTap: () async {
            await ref.read(authControllerProvider.notifier).logout();
            if (context.mounted) context.go(AppRoutes.login);
          },
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final UserEntity user;
  const _Header({required this.user});

  @override
  Widget build(BuildContext context) {
    final initial =
        user.username.isNotEmpty ? user.username.characters.first : '?';
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.4),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            initial.toUpperCase(),
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                user.username,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (user.isVerifiedReporter) ...[
              const SizedBox(width: 8),
              const VerifiedBadge(size: 18, showLabel: true),
            ],
          ],
        ),
        const SizedBox(height: 10),
        RankBadge(rank: user.displayRank, points: user.points),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  final UserEntity user;
  const _StatsRow({required this.user});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.bolt,
            value: '${user.points}',
            label: 'נקודות',
            color: AppColors.gold,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.campaign,
            value: '${user.totalReports}',
            label: 'דיווחים',
            color: AppColors.primaryLight,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.verified,
            value: '${(user.accuracy * 100).round()}%',
            label: 'דיוק',
            color: AppColors.statusClean,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.local_fire_department,
            value: '${user.streakDays} ימים',
            label: 'רצף',
            color: AppColors.statusActive,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RankProgress extends StatelessWidget {
  final int points;
  const _RankProgress({required this.points});

  @override
  Widget build(BuildContext context) {
    final ranks = AppConstants.ranks;

    // Find current rank floor and the next rank threshold.
    var currentIndex = 0;
    for (var i = 0; i < ranks.length; i++) {
      if (points >= ranks[i].minPoints) currentIndex = i;
    }

    final isMax = currentIndex >= ranks.length - 1;
    final currentRank = ranks[currentIndex];

    if (isMax) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.emoji_events, color: AppColors.gold),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'הגעת לדרגה הגבוהה ביותר — ${currentRank.name}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final nextRank = ranks[currentIndex + 1];
    final floor = currentRank.minPoints;
    final ceil = nextRank.minPoints;
    final remaining = ceil - points;
    final span = (ceil - floor);
    final progress = span <= 0 ? 0.0 : ((points - floor) / span).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                currentRank.name,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                nextRank.name,
                style: const TextStyle(
                  color: AppColors.primaryLight,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: AppColors.surfaceVariant,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.primaryLight),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'עוד $remaining נקודות ל${nextRank.name}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        isDestructive ? AppColors.statusActive : AppColors.textPrimary;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: ListTile(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Icon(icon, color: color),
        title: Text(
          label,
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
        trailing: const Icon(
          Icons.chevron_left,
          color: AppColors.textSecondary,
        ),
        onTap: onTap,
      ),
    );
  }
}
