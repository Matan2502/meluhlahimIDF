import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../shared/domain/entities/location_entity.dart';
import '../../../locations/presentation/providers/locations_provider.dart';
import '../widgets/marker_factory.dart';
// Native browser geolocation on web; harmless stub elsewhere.
import 'web_geo_stub.dart' if (dart.library.html) 'web_geo.dart';

/// Which locations the map shows.
enum MapFilter { mine, all }

final mapFilterProvider = StateProvider<MapFilter>((_) => MapFilter.mine);

/// Built once, cached for the session — the custom marker bitmaps.
final markerIconsProvider = FutureProvider<MarkerIcons>((_) => buildMarkerIcons());

/// Location permission lifecycle.
enum LocPerm { checking, needsRequest, granted, denied, deniedForever, serviceOff }

class GeoPoint {
  final double lat;
  final double lng;
  const GeoPoint(this.lat, this.lng);
}

class LocationState {
  final LocPerm perm;
  final GeoPoint? position;
  const LocationState(this.perm, [this.position]);
  bool get granted => perm == LocPerm.granted;
}

/// Manages the location permission + current position. Does NOT auto-prompt;
/// it only probes the existing permission on build. The browser/OS prompt is
/// triggered explicitly by [request] (from a user tap) so it appears reliably.
class LocationController extends Notifier<LocationState> {
  @override
  LocationState build() {
    Future.microtask(_probe);
    return const LocationState(LocPerm.checking);
  }

  Future<void> _probe() async {
    // On web we never auto-prompt — just show the "enable" banner and let the
    // user tap (which calls the native browser API in [request]).
    if (kIsWeb) {
      state = const LocationState(LocPerm.needsRequest);
      return;
    }
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        state = const LocationState(LocPerm.serviceOff);
        return;
      }
      final p = await Geolocator.checkPermission();
      if (p == LocationPermission.always || p == LocationPermission.whileInUse) {
        final pos = await Geolocator.getCurrentPosition();
        state = LocationState(LocPerm.granted, GeoPoint(pos.latitude, pos.longitude));
      } else if (p == LocationPermission.deniedForever) {
        state = const LocationState(LocPerm.deniedForever);
      } else {
        state = const LocationState(LocPerm.needsRequest);
      }
    } catch (_) {
      state = const LocationState(LocPerm.needsRequest);
    }
  }

  /// Triggered by a user tap.
  Future<void> request() async {
    if (kIsWeb) {
      // Call the browser's NATIVE geolocation FIRST (no preceding awaits) so the
      // user gesture is preserved and the permission prompt actually appears.
      final r = await webGetPosition();
      if (r.lat != null && r.lng != null) {
        state = LocationState(LocPerm.granted, GeoPoint(r.lat!, r.lng!));
      } else if (r.error == 1) {
        state = const LocationState(LocPerm.deniedForever); // blocked
      } else {
        state = const LocationState(LocPerm.denied);
      }
      return;
    }

    // ---- Mobile (geolocator native dialogs) ----
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) {
        p = await Geolocator.requestPermission();
      }
      if (p == LocationPermission.deniedForever) {
        state = const LocationState(LocPerm.deniedForever);
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      state = LocationState(LocPerm.granted, GeoPoint(pos.latitude, pos.longitude));
    } catch (_) {
      state = const LocationState(LocPerm.denied);
    }
  }
}

final myLocationProvider =
    NotifierProvider<LocationController, LocationState>(LocationController.new);

/// Locations to plot, honouring the filter and only those with coordinates.
final mapLocationsProvider = Provider<AsyncValue<List<LocationEntity>>>((ref) {
  final filter = ref.watch(mapFilterProvider);
  final source = filter == MapFilter.all
      ? ref.watch(allLocationsProvider)
      : ref.watch(subscribedLocationsProvider);
  return source.whenData(
    (list) => list.where((l) => l.hasCoordinates).toList(),
  );
});

class NearbyLocation {
  final LocationEntity location;
  final double meters;
  const NearbyLocation(this.location, this.meters);

  String get distanceLabel => meters < 1000
      ? '${meters.round()} מ׳'
      : '${(meters / 1000).toStringAsFixed(1)} ק״מ';
}

/// Active (מ"צ) locations within ~25 km of the user, nearest first.
final nearbyActiveProvider = Provider<List<NearbyLocation>>((ref) {
  final pos = ref.watch(myLocationProvider).position;
  if (pos == null) return const [];
  final all = ref.watch(allLocationsProvider).valueOrNull ?? const [];
  const radiusMeters = 25000.0;

  final result = <NearbyLocation>[];
  for (final loc in all) {
    if (loc.status != LocationStatus.active || !loc.hasCoordinates) continue;
    final d = Geolocator.distanceBetween(
      pos.lat,
      pos.lng,
      loc.lat!,
      loc.lng!,
    );
    if (d <= radiusMeters) result.add(NearbyLocation(loc, d));
  }
  result.sort((a, b) => a.meters.compareTo(b.meters));
  return result;
});
