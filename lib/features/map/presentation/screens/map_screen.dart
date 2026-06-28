import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/domain/entities/location_entity.dart';
import '../../../../shared/presentation/widgets/empty_state.dart';
import '../../../../shared/presentation/widgets/status_dot.dart';
import '../../../locations/presentation/providers/locations_provider.dart';
import '../providers/map_provider.dart';
import '../widgets/marker_factory.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../shared/domain/entities/report_entity.dart';
import '../../../reports/presentation/providers/reports_provider.dart';
import '../../../reports/presentation/screens/create_report_screen.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  static const LatLng _israelCenter = LatLng(31.5, 34.9);

  GoogleMapController? _controller;
  bool _centeredOnUser = false;
  bool _showLegend = false;
  double _zoom = 7.2; // tracked for Dart-side clustering

  void _maybeCenterOnUser() {
    final pos = ref.read(myLocationProvider).position;
    if (pos != null && _controller != null && !_centeredOnUser) {
      _centeredOnUser = true;
      _controller!.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(pos.lat, pos.lng), 12),
      );
    }
  }

  Future<void> _goToMyLocation() async {
    final pos = ref.read(myLocationProvider).position;
    if (pos != null) {
      _controller?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(pos.lat, pos.lng), 13),
      );
      return;
    }
    // Not granted yet — ask now (user gesture → reliable prompt).
    _centeredOnUser = false;
    await ref.read(myLocationProvider.notifier).request();
    if (!mounted) return;
    final refreshed = ref.read(myLocationProvider).position;
    if (refreshed != null) {
      _controller?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(refreshed.lat, refreshed.lng),
          13,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('לא ניתן לאתר את המיקום שלך — אפשר הרשאת מיקום',
              textAlign: TextAlign.right),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ---- Dart-side grid clustering (Web-Mercator), reliable on all platforms --
  static const double _cellPx = 68;

  double _worldX(double lng) => (lng + 180.0) / 360.0;
  double _worldY(double lat) {
    final s = math.sin(lat * math.pi / 180.0).clamp(-0.9999, 0.9999);
    return 0.5 - math.log((1 + s) / (1 - s)) / (4 * math.pi);
  }

  Set<Marker> _buildMarkers(
    List<LocationEntity> locations,
    MarkerIcons? icons,
    GeoPoint? me,
  ) {
    final markers = <Marker>{};
    final withCoords =
        locations.where((l) => l.hasCoordinates).toList(growable: false);

    // Group locations into grid cells whose size scales with zoom.
    final scale = 256.0 * math.pow(2.0, _zoom);
    final groups = <String, List<LocationEntity>>{};
    for (final loc in withCoords) {
      final px = _worldX(loc.lng!) * scale;
      final py = _worldY(loc.lat!) * scale;
      final key = '${(px / _cellPx).floor()}_${(py / _cellPx).floor()}';
      (groups[key] ??= <LocationEntity>[]).add(loc);
    }

    for (final group in groups.values) {
      if (group.length == 1 || icons == null) {
        for (final loc in group) {
          markers.add(
            Marker(
              markerId: MarkerId(loc.id),
              position: LatLng(loc.lat!, loc.lng!),
              icon: icons?.forLocation(loc.type, loc.status) ??
                  BitmapDescriptor.defaultMarkerWithHue(_fallbackHue(loc.status)),
              anchor: const Offset(0.5, 0.5),
              zIndexInt: loc.status == LocationStatus.active ? 2 : 1,
              onTap: () => _showLocationSheet(loc),
            ),
          );
        }
      } else {
        // Cluster bubble at the group centroid.
        final lat =
            group.map((l) => l.lat!).reduce((a, b) => a + b) / group.length;
        final lng =
            group.map((l) => l.lng!).reduce((a, b) => a + b) / group.length;
        final center = LatLng(lat, lng);
        markers.add(
          Marker(
            markerId: MarkerId('cluster_${group.first.id}'),
            position: center,
            icon: icons.clusterIcon(group.length),
            anchor: const Offset(0.5, 0.5),
            zIndexInt: 4,
            onTap: () => _controller?.animateCamera(
              CameraUpdate.newLatLngZoom(center, _zoom + 2),
            ),
          ),
        );
      }
    }

    if (me != null && icons != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('__me__'),
          position: LatLng(me.lat, me.lng),
          icon: icons.myLocation,
          anchor: const Offset(0.5, 0.5),
          zIndexInt: 5,
          consumeTapEvents: true,
        ),
      );
    }
    return markers;
  }

  double _fallbackHue(LocationStatus status) {
    switch (status) {
      case LocationStatus.active:
        return BitmapDescriptor.hueRed;
      case LocationStatus.clean:
        return BitmapDescriptor.hueGreen;
      case LocationStatus.unknown:
        return BitmapDescriptor.hueAzure;
    }
  }

  void _showLocationSheet(LocationEntity loc) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Consumer(
          builder: (ctx, ref, _) {
            final reports =
                ref.watch(activeLocationReportsProvider(loc.id)).valueOrNull ??
                    const <ReportEntity>[];
            return DraggableScrollableSheet(
              initialChildSize: reports.isEmpty ? 0.42 : 0.55,
              minChildSize: 0.28,
              maxChildSize: 0.80,
              expand: false,
              builder: (_, controller) {
                return Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: SingleChildScrollView(
                    controller: controller,
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // drag handle
                            Center(
                              child: Container(
                                width: 40,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: AppColors.divider,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            // location header
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: loc.status.color
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(iconForType(loc.type),
                                      color: loc.status.color),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        loc.name,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 19,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${loc.typeLabel} · ${loc.city}',
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            // status row
                            Row(
                              children: [
                                StatusDot(status: loc.status),
                                const SizedBox(width: 8),
                                Text(
                                  loc.status.label,
                                  style: TextStyle(
                                    color: loc.status.color,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            // active reports
                            if (reports.isNotEmpty) ...[
                              const Divider(
                                  height: 24, color: AppColors.divider),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    const Icon(Icons.warning_amber_rounded,
                                        color: AppColors.statusActive,
                                        size: 16),
                                    const SizedBox(width: 6),
                                    Text(
                                      'דיווחים פעילים (${reports.length})',
                                      style: const TextStyle(
                                        color: AppColors.statusActive,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              for (final r in reports) _MiniReportTile(report: r),
                            ],
                            const SizedBox(height: 20),
                            // buttons
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.of(sheetContext).pop();
                                  context.push(
                                      AppRoutes.locationDetail(loc.id));
                                },
                                icon: const Icon(Icons.info_outline),
                                label: const Text('פרטים ודיווחים'),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(sheetContext).pop();
                                  context.push(
                                    AppRoutes.report,
                                    extra:
                                        CreateReportArgs(locationId: loc.id),
                                  );
                                },
                                icon: const Icon(Icons.add_alert),
                                label: const Text('דווח'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.statusActive,
                                  side: const BorderSide(
                                      color: AppColors.statusActive),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _showNearbySheet(List<NearbyLocation> items) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'דיווחי מ"צ פעילים בקרבתך',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final n = items[i];
                      return ListTile(
                        leading: Icon(iconForType(n.location.type),
                            color: AppColors.statusActive),
                        title: Text(n.location.name,
                            style:
                                const TextStyle(color: AppColors.textPrimary)),
                        subtitle: Text(
                          '${n.location.typeLabel} · ${n.distanceLabel} ממך',
                          style:
                              const TextStyle(color: AppColors.textSecondary),
                        ),
                        trailing: const Icon(Icons.chevron_left,
                            color: AppColors.textSecondary),
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          context.push(AppRoutes.locationDetail(n.location.id));
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Re-center once the position resolves.
    ref.listen<LocationState>(myLocationProvider, (_, _) {
      _maybeCenterOnUser();
    });

    final filter = ref.watch(mapFilterProvider);
    final locationsAsync = ref.watch(mapLocationsProvider);
    final icons = ref.watch(markerIconsProvider).valueOrNull;
    final loc = ref.watch(myLocationProvider);
    final me = loc.position;
    final nearby = ref.watch(nearbyActiveProvider);

    return Scaffold(
      body: locationsAsync.when(
        loading: () => const LoadingState(message: 'טוען מפה...'),
        error: (e, _) => ErrorStateWidget(
          message: 'שגיאה בטעינת המפה',
          onRetry: () => ref.invalidate(allLocationsProvider),
        ),
        data: (locations) {
          final markers = _buildMarkers(locations, icons, me);
          return Stack(
            children: [
              SizedBox.expand(
                child: GoogleMap(
                  initialCameraPosition: const CameraPosition(
                    target: _israelCenter,
                    zoom: 7.2,
                  ),
                  markers: markers,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                  compassEnabled: false,
                  onCameraMove: (cp) => _zoom = cp.zoom,
                  onCameraIdle: () {
                    if (mounted) setState(() {}); // re-cluster at the new zoom
                  },
                  onMapCreated: (controller) {
                    _controller = controller;
                    _maybeCenterOnUser();
                  },
                ),
              ),

              // Top: filter + nearby banner.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: Column(
                      children: [
                        _FilterBar(
                          filter: filter,
                          onChanged: (f) => ref
                              .read(mapFilterProvider.notifier)
                              .state = f,
                        ),
                        if (!loc.granted &&
                            loc.perm != LocPerm.checking) ...[
                          const SizedBox(height: 8),
                          _LocationPermBanner(
                            perm: loc.perm,
                            onEnable: () =>
                                ref.read(myLocationProvider.notifier).request(),
                          ),
                        ],
                        if (nearby.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _NearbyBanner(
                            count: nearby.length,
                            onTap: () => _showNearbySheet(nearby),
                          ),
                        ],
                        if (filter == MapFilter.mine && locations.isEmpty) ...[
                          const SizedBox(height: 8),
                          _HintCard(
                            text: 'אין בסיסים במעקב להצגה',
                            actionLabel: 'הצג את כל המיקומים',
                            onAction: () => ref
                                .read(mapFilterProvider.notifier)
                                .state = MapFilter.all,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // Legend (collapsible) — bottom-LEFT so it doesn't collide with
              // the action FABs (which sit bottom-right under RTL startFloat).
              Positioned(
                bottom: 20,
                left: 12,
                child: _LegendFab(
                  expanded: _showLegend,
                  onToggle: () => setState(() => _showLegend = !_showLegend),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'map_locate',
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.primaryLight,
            onPressed: _goToMyLocation,
            child: const Icon(Icons.my_location),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'map_add',
            backgroundColor: AppColors.primary,
            onPressed: () => context.push(AppRoutes.requestLocation),
            icon: const Icon(Icons.add_location_alt),
            label: const Text('הוסף מיקום'),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final MapFilter filter;
  final ValueChanged<MapFilter> onChanged;
  const _FilterBar({required this.filter, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(14),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            _seg('הבסיסים שלי', MapFilter.mine),
            _seg('הכל', MapFilter.all),
          ],
        ),
      ),
    );
  }

  Widget _seg(String label, MapFilter value) {
    final selected = filter == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _NearbyBanner extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _NearbyBanner({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.statusActive,
      borderRadius: BorderRadius.circular(14),
      elevation: 4,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$count דיווחי מ"צ פעילים בקרבתך',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(Icons.chevron_left, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationPermBanner extends StatelessWidget {
  final LocPerm perm;
  final VoidCallback onEnable;
  const _LocationPermBanner({required this.perm, required this.onEnable});

  @override
  Widget build(BuildContext context) {
    final text = switch (perm) {
      LocPerm.serviceOff => 'שירותי המיקום כבויים — הפעל ונסה שוב',
      LocPerm.deniedForever =>
        'המיקום חסום לאתר. לחץ על 🔒 שליד הכתובת → הרשאות → מיקום → "אפשר", ורענן.',
      _ => 'אפשר מיקום כדי לראות דיווחי מ"צ בקרבתך',
    };
    final btnLabel = perm == LocPerm.needsRequest ? 'אפשר מיקום' : 'נסה שוב';
    return Material(
      color: AppColors.surface.withValues(alpha: 0.96),
      borderRadius: BorderRadius.circular(14),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        child: Row(
          children: [
            const Icon(Icons.location_on, color: AppColors.primaryLight),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text,
                  style: const TextStyle(
                      color: AppColors.textPrimary, fontSize: 13)),
            ),
            const SizedBox(width: 6),
            FilledButton(onPressed: onEnable, child: Text(btnLabel)),
          ],
        ),
      ),
    );
  }
}

class _HintCard extends StatelessWidget {
  final String text;
  final String actionLabel;
  final VoidCallback onAction;
  const _HintCard({
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(14),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        child: Row(
          children: [
            Expanded(
              child: Text(text,
                  style: const TextStyle(color: AppColors.textSecondary)),
            ),
            TextButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}

/// A floating legend that expands to show what each marker means.
class _LegendFab extends StatelessWidget {
  final bool expanded;
  final VoidCallback onToggle;
  const _LegendFab({required this.expanded, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    if (!expanded) {
      return FloatingActionButton.small(
        heroTag: 'map_legend',
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        onPressed: onToggle,
        child: const Icon(Icons.layers_outlined),
      );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('מקרא',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700)),
              GestureDetector(
                onTap: onToggle,
                child: const Icon(Icons.close,
                    size: 18, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const _LegendRow(color: AppColors.statusActive, label: 'מ"צ פעיל'),
          const SizedBox(height: 6),
          const _LegendRow(color: AppColors.statusClean, label: 'נקי'),
          const SizedBox(height: 6),
          const _LegendRow(color: AppColors.statusUnknown, label: 'לא ידוע'),
          const Divider(height: 18, color: AppColors.divider),
          const _LegendIconRow(icon: Icons.shield, label: 'בסיס'),
          const SizedBox(height: 6),
          const _LegendIconRow(icon: Icons.train, label: 'תחנת רכבת'),
          const SizedBox(height: 6),
          const _LegendIconRow(icon: Icons.directions_bus, label: 'תחנה מרכזית'),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendRow({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(label,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13)),
      ],
    );
  }
}

class _LegendIconRow extends StatelessWidget {
  final IconData icon;
  final String label;
  const _LegendIconRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Text(label,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13)),
      ],
    );
  }
}

class _MiniReportTile extends StatelessWidget {
  final ReportEntity report;
  const _MiniReportTile({required this.report});

  @override
  Widget build(BuildContext context) {
    final isClean = report.type == ReportType.clean;
    final typeColor =
        isClean ? AppColors.statusClean : AppColors.statusActive;
    final typeIcon = switch (report.type) {
      ReportType.mp => Icons.local_police,
      ReportType.rsr => Icons.star,
      ReportType.clean => Icons.check_circle,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: typeColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(typeIcon, color: typeColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report.typeLabel +
                      (report.mpCount != null ? ' · ${report.mpCount}' : ''),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    fontSize: 13,
                  ),
                ),
                if (report.description != null &&
                    report.description!.isNotEmpty)
                  Text(
                    report.description!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12),
                  ),
                Text(
                  '${report.username} · ${report.createdAt.timeAgo}',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.thumb_up_outlined,
                  size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 3),
              Text(
                '${report.upvotes}',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
