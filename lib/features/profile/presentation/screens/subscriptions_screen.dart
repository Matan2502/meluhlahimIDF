import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../shared/presentation/widgets/empty_state.dart';
import '../../../../shared/presentation/widgets/location_card.dart';
import '../../../locations/presentation/providers/locations_provider.dart';

class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationsAsync = ref.watch(subscribedLocationsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('הבסיסים שלי')),
      body: locationsAsync.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorStateWidget(
          message: 'שגיאה בטעינת המנויים',
          onRetry: () => ref.invalidate(subscribedLocationsProvider),
        ),
        data: (locations) {
          if (locations.isEmpty) {
            return EmptyState(
              icon: Icons.notifications_off_outlined,
              title: 'אין בסיסים במעקב',
              subtitle: 'הירשם לבסיסים כדי לקבל עדכונים על מ"צ ורס"ר',
              action: FilledButton.icon(
                onPressed: () => context.push(AppRoutes.browse),
                icon: const Icon(Icons.search),
                label: const Text('עיון בבסיסים'),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: locations.length,
            itemBuilder: (context, index) {
              final loc = locations[index];
              return LocationCard(
                location: loc,
                isSubscribed: true,
                onTap: () => context.push(AppRoutes.locationDetail(loc.id)),
                onToggleSubscribe: () async {
                  final error = await ref
                      .read(subscriptionControllerProvider)
                      .toggle(loc.id, true);
                  if (!context.mounted) return;
                  context.showSnack(
                    error ?? 'הוסר המעקב אחר ${loc.name}',
                    isError: error != null,
                  );
                },
              )
                  .animate()
                  .fadeIn(delay: (index * 40).ms, duration: 250.ms)
                  .slideX(begin: 0.05, end: 0);
            },
          );
        },
      ),
    );
  }
}
