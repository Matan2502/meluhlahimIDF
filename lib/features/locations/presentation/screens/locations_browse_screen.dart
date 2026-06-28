import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../shared/presentation/widgets/empty_state.dart';
import '../../../../shared/presentation/widgets/location_card.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/locations_provider.dart';

class LocationsBrowseScreen extends ConsumerWidget {
  const LocationsBrowseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationsAsync = ref.watch(filteredLocationsProvider);
    final subscribedIds =
        ref.watch(currentUserProvider).value?.subscribedLocationIds ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('עיון בבסיסים'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.requestLocation),
        icon: const Icon(Icons.add_location_alt),
        label: const Text('בקש בסיס חדש'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              textInputAction: TextInputAction.search,
              onChanged: (value) =>
                  ref.read(locationSearchProvider.notifier).state = value,
              decoration: InputDecoration(
                hintText: 'חיפוש לפי שם או עיר',
                prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
              ),
            ),
          ),
          Expanded(
            child: locationsAsync.when(
              loading: () => const LoadingState(),
              error: (_, _) => ErrorStateWidget(
                message: 'שגיאה בטעינת הבסיסים',
                onRetry: () => ref.invalidate(allLocationsProvider),
              ),
              data: (locations) {
                if (locations.isEmpty) {
                  return const EmptyState(
                    icon: Icons.location_off,
                    title: 'לא נמצאו בסיסים',
                    subtitle: 'נסה חיפוש אחר או בקש להוסיף בסיס חדש',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 96, top: 4),
                  itemCount: locations.length,
                  itemBuilder: (context, index) {
                    final loc = locations[index];
                    final isSubscribed = subscribedIds.contains(loc.id);
                    return LocationCard(
                      location: loc,
                      isSubscribed: isSubscribed,
                      onTap: () =>
                          context.push(AppRoutes.locationDetail(loc.id)),
                      onToggleSubscribe: () async {
                        final error = await ref
                            .read(subscriptionControllerProvider)
                            .toggle(loc.id, isSubscribed);
                        if (error != null && context.mounted) {
                          context.showSnack(error, isError: true);
                        }
                      },
                    )
                        .animate()
                        .fadeIn(duration: 250.ms, delay: (30 * index).ms)
                        .slideY(begin: 0.1, end: 0);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
