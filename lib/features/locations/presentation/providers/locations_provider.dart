import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../shared/domain/entities/location_entity.dart';
import '../../../../shared/domain/entities/zone_entity.dart';

/// All active locations (browse + map).
final allLocationsProvider = StreamProvider<List<LocationEntity>>((ref) {
  return ref.watch(locationRepositoryProvider).watchAllLocations();
});

/// Locations the signed-in user follows (home feed).
final subscribedLocationsProvider = StreamProvider<List<LocationEntity>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  final ids = user?.subscribedLocationIds ?? const [];
  if (ids.isEmpty) return Stream.value(<LocationEntity>[]);
  return ref.watch(locationRepositoryProvider).watchSubscribedLocations(ids);
});

/// Single location detail.
final locationProvider = FutureProvider.family<LocationEntity?, String>((ref, id) async {
  final result = await ref.watch(locationRepositoryProvider).getLocation(id);
  return result.fold((_) => null, (loc) => loc);
});

/// Zones for a location.
final zonesProvider = StreamProvider.family<List<ZoneEntity>, String>((ref, locationId) {
  return ref.watch(locationRepositoryProvider).watchZones(locationId);
});

/// Free-text search filter for the browse screen.
final locationSearchProvider = StateProvider<String>((_) => '');

final filteredLocationsProvider = Provider<AsyncValue<List<LocationEntity>>>((ref) {
  final all = ref.watch(allLocationsProvider);
  final query = ref.watch(locationSearchProvider).trim();
  return all.whenData((list) {
    if (query.isEmpty) return list;
    return list
        .where((l) => l.name.contains(query) || l.city.contains(query))
        .toList();
  });
});

/// Subscribe / unsubscribe action controller.
class SubscriptionController {
  final Ref _ref;
  SubscriptionController(this._ref);

  Future<String?> toggle(String locationId, bool currentlySubscribed) async {
    final user = _ref.read(currentUserProvider).valueOrNull;
    if (user == null) return 'יש להתחבר תחילה';
    final repo = _ref.read(locationRepositoryProvider);
    final result = currentlySubscribed
        ? await repo.unsubscribeFromLocation(locationId, user.uid)
        : await repo.subscribeToLocation(locationId, user.uid);
    return result.fold((f) => f.message, (_) => null);
  }
}

final subscriptionControllerProvider =
    Provider<SubscriptionController>((ref) => SubscriptionController(ref));

/// Request-new-location action.
class LocationRequestController {
  final Ref _ref;
  LocationRequestController(this._ref);

  Future<String?> submit({
    required String name,
    required LocationType type,
    required String city,
    String? notes,
    double? lat,
    double? lng,
  }) async {
    final user = _ref.read(currentUserProvider).valueOrNull;
    if (user == null) return 'יש להתחבר תחילה';
    final result = await _ref.read(locationRepositoryProvider).requestNewLocation(
          requesterId: user.uid,
          name: name,
          type: type.name,
          city: city,
          lat: lat,
          lng: lng,
          notes: notes,
        );
    return result.fold((f) => f.message, (_) => null);
  }
}

final locationRequestControllerProvider =
    Provider<LocationRequestController>((ref) => LocationRequestController(ref));
