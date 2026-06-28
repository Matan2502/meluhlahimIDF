import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../shared/domain/entities/location_entity.dart';
import '../../../../shared/presentation/widgets/empty_state.dart';
import '../../../../shared/presentation/widgets/location_card.dart';
import '../../../../shared/presentation/widgets/verified_badge.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../locations/presentation/providers/locations_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscribedAsync = ref.watch(subscribedLocationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('הבסיסים שלי'),
        actions: [
          IconButton(
            tooltip: 'חיפוש בסיסים',
            icon: const Icon(Icons.search),
            onPressed: () => context.push(AppRoutes.browse),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(subscribedLocationsProvider);
        },
        child: subscribedAsync.when(
          data: (locations) => _Body(locations: locations),
          loading: () => const LoadingState(),
          error: (_, _) => ErrorStateWidget(
            message: 'שגיאה בטעינת הבסיסים',
            onRetry: () => ref.invalidate(subscribedLocationsProvider),
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  final List<LocationEntity> locations;
  const _Body({required this.locations});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEmpty = locations.isEmpty;

    return ListView(
      // AlwaysScrollable so pull-to-refresh works even when the list is short.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const _GreetingHeader(),
        if (isEmpty)
          // Keep the empty state on-screen and inside the scroll view.
          SizedBox(
            height: context.screenSize.height * 0.55,
            child: EmptyState(
              icon: Icons.notifications_off,
              title: 'עדיין לא נרשמת לאף בסיס',
              subtitle: 'הירשם לבסיסים שלך כדי לקבל עדכונים',
              action: ElevatedButton(
                onPressed: () => context.push(AppRoutes.browse),
                child: const Text('עיון בבסיסים'),
              ),
            ),
          )
        else
          ...locations.map(
            (loc) => LocationCard(
              location: loc,
              isSubscribed: true,
              onTap: () => context.push(AppRoutes.locationDetail(loc.id)),
              onToggleSubscribe: () async {
                final error = await ref
                    .read(subscriptionControllerProvider)
                    .toggle(loc.id, true);
                if (!context.mounted) return;
                if (error != null) {
                  context.showSnack(error, isError: true);
                } else {
                  context.showSnack('הוסרת מ${loc.name}');
                }
              },
            ),
          ),
      ],
    );
  }
}

class _GreetingHeader extends ConsumerWidget {
  const _GreetingHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    if (user == null) return const SizedBox(height: 8);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'שלום, ${user.username}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (user.isVerifiedReporter) const VerifiedBadge(size: 18),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                RankBadge(rank: user.displayRank, points: user.points),
                const SizedBox(width: 10),
                _PointsChip(points: user.points),
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.05, end: 0);
  }
}

class _PointsChip extends StatelessWidget {
  final int points;
  const _PointsChip({required this.points});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bolt, size: 14, color: AppColors.gold),
          const SizedBox(width: 4),
          Text(
            '$points נק׳',
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
