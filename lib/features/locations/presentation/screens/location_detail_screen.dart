import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../shared/domain/entities/location_entity.dart';
import '../../../../shared/domain/entities/report_entity.dart';
import '../../../../shared/domain/entities/zone_entity.dart';
import '../../../../shared/presentation/widgets/empty_state.dart';
import '../../../../shared/presentation/widgets/report_card.dart';
import '../../../../shared/presentation/widgets/status_dot.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../reports/presentation/providers/reports_provider.dart';
import '../../../reports/presentation/screens/create_report_screen.dart';
import '../providers/locations_provider.dart';

class LocationDetailScreen extends ConsumerStatefulWidget {
  const LocationDetailScreen({super.key, required this.locationId});

  final String locationId;

  @override
  ConsumerState<LocationDetailScreen> createState() =>
      _LocationDetailScreenState();
}

class _LocationDetailScreenState extends ConsumerState<LocationDetailScreen> {
  int _zoneVersion = 0;

  @override
  Widget build(BuildContext context) {
    final locationAsync = ref.watch(locationProvider(widget.locationId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('פרטי בסיס'),
        actions: [
          IconButton(
            tooltip: 'הוסף אזור',
            icon: const Icon(Icons.add),
            onPressed: () => _showAddZoneDialog(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(
          AppRoutes.report,
          extra: CreateReportArgs(locationId: widget.locationId),
        ),
        icon: const Icon(Icons.add_alert),
        label: const Text('דווח'),
      ),
      body: locationAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => ErrorStateWidget(
          message: 'שגיאה בטעינת הבסיס',
          onRetry: () => ref.invalidate(locationProvider(widget.locationId)),
        ),
        data: (location) {
          if (location == null) {
            return const EmptyState(
              icon: Icons.location_off,
              title: 'הבסיס לא נמצא',
            );
          }
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _LocationHeader(location: location),
              ),
              _ActiveBaseReports(locationId: widget.locationId),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      const Icon(Icons.grid_view_rounded,
                          size: 18, color: AppColors.textSecondary),
                      const SizedBox(width: 8),
                      Text(
                        'אזורים',
                        style: context.text.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              _ZonesList(
                key: ValueKey(_zoneVersion),
                locationId: widget.locationId,
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showAddZoneDialog(BuildContext context) async {
    final controller = TextEditingController();
    final added = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        var saving = false;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              title: const Text('הוספת אזור'),
              content: TextField(
                controller: controller,
                autofocus: true,
                enabled: !saving,
                decoration: const InputDecoration(
                  hintText: 'שם האזור (לדוגמה: שער ראשי)',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('ביטול'),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final name = controller.text.trim();
                          if (name.isEmpty) {
                            context.showSnack('יש להזין שם אזור',
                                isError: true);
                            return;
                          }
                          setState(() => saving = true);
                          final result = await ref
                              .read(locationRepositoryProvider)
                              .createZone(
                                  locationId: widget.locationId, name: name);
                          if (!dialogContext.mounted) return;
                          result.fold(
                            (failure) {
                              setState(() => saving = false);
                              context.showSnack(failure.message, isError: true);
                            },
                            (_) => Navigator.pop(dialogContext, true),
                          );
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('הוסף'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
    if (added == true && mounted) {
      setState(() => _zoneVersion++);
      ref.invalidate(zonesProvider(widget.locationId));
      if (context.mounted) context.showSnack('האזור נוסף בהצלחה');
    }
  }
}

class _LocationHeader extends ConsumerWidget {
  const _LocationHeader({required this.location});

  final LocationEntity location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSubscribed = ref
            .watch(currentUserProvider)
            .value
            ?.subscribedLocationIds
            .contains(location.id) ??
        false;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: location.status.color.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusDot(status: location.status, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  location.name,
                  style: context.text.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${location.typeLabel} · ${location.city}',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Text(
            location.status.label,
            style: TextStyle(
              color: location.status.color,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    final error = await ref
                        .read(subscriptionControllerProvider)
                        .toggle(location.id, isSubscribed);
                    if (error != null && context.mounted) {
                      context.showSnack(error, isError: true);
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: isSubscribed
                        ? AppColors.surfaceVariant
                        : AppColors.primary,
                    foregroundColor: AppColors.textPrimary,
                  ),
                  icon: Icon(isSubscribed
                      ? Icons.notifications_active
                      : Icons.notifications_none),
                  label: Text(isSubscribed ? 'עוקב' : 'עקוב'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      context.push(AppRoutes.heatmap(location.id)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.divider),
                  ),
                  icon: const Icon(Icons.insights),
                  label: const Text('היסטוריה'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Live list of all ACTIVE reports across the whole base (every zone),
/// newest first — so opening a base shows the current activity with the
/// reporter's name + how long ago, without expanding each zone.
class _ActiveBaseReports extends ConsumerWidget {
  const _ActiveBaseReports({required this.locationId});

  final String locationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports =
        ref.watch(activeLocationReportsProvider(locationId)).valueOrNull ??
            const <ReportEntity>[];
    if (reports.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    final zones = ref.watch(zonesProvider(locationId)).valueOrNull ?? const [];
    final zoneNames = {for (final z in zones) z.id: z.name};

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  const Icon(Icons.notifications_active_outlined,
                      size: 18, color: AppColors.statusActive),
                  const SizedBox(width: 8),
                  Text(
                    'דיווחים פעילים בבסיס',
                    style: context.text.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '(${reports.length})',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            );
          }
          final report = reports[index - 1];
          return ReportCard(
            report: report,
            zoneName: zoneNames[report.zoneId],
            onVote: (v) async {
              final error =
                  await ref.read(reportControllerProvider).vote(report.id, v);
              if (error != null && context.mounted) {
                context.showSnack(error, isError: true);
              }
            },
          );
        },
        childCount: reports.length + 1,
      ),
    );
  }
}

class _ZonesList extends ConsumerWidget {
  const _ZonesList({super.key, required this.locationId});

  final String locationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zonesAsync = ref.watch(zonesProvider(locationId));

    return zonesAsync.when(
      loading: () => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: LoadingState(),
        ),
      ),
      error: (_, _) => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: ErrorStateWidget(message: 'שגיאה בטעינת האזורים'),
        ),
      ),
      data: (zones) {
        if (zones.isEmpty) {
          return const SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.grid_off,
              title: 'אין אזורים עדיין',
              subtitle: 'הוסף אזור דרך כפתור ה־+ למעלה',
            ),
          );
        }
        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => _ZoneTile(zone: zones[index]),
            childCount: zones.length,
          ),
        );
      },
    );
  }
}

class _ZoneTile extends ConsumerStatefulWidget {
  const _ZoneTile({required this.zone});

  final ZoneEntity zone;

  @override
  ConsumerState<_ZoneTile> createState() => _ZoneTileState();
}

class _ZoneTileState extends ConsumerState<_ZoneTile> {
  bool _expanded = false;

  Future<void> _vote(String reportId, int vote) async {
    final error =
        await ref.read(reportControllerProvider).vote(reportId, vote);
    if (error != null && mounted) {
      context.showSnack(error, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final zone = widget.zone;
    final activeReportAsync = ref.watch(activeZoneReportProvider(zone.id));
    final activeReport = activeReportAsync.value;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  StatusDot(status: zone.status, size: 12),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      zone.name,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    zone.status.label,
                    style: TextStyle(
                      color: zone.status.color,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (activeReport != null) ...[
            _ActiveReportBanner(report: activeReport),
            ReportCard(
              report: activeReport,
              onVote: (v) => _vote(activeReport.id, v),
            ),
          ],
          if (_expanded) _RecentReports(zoneId: zone.id, onVote: _vote),
        ],
      ),
    );
  }
}

class _ActiveReportBanner extends StatelessWidget {
  const _ActiveReportBanner({required this.report});

  final ReportEntity report;

  @override
  Widget build(BuildContext context) {
    final remaining = report.timeRemaining;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.statusActive.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.statusActive.withValues(alpha: 0.4),
        ),
      ),
      child: Text(
        '⚠️ ${report.typeLabel} פעיל${remaining != null ? ' · ${remaining.short}' : ''}',
        style: const TextStyle(
          color: AppColors.statusActive,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _RecentReports extends ConsumerWidget {
  const _RecentReports({required this.zoneId, required this.onVote});

  final String zoneId;
  final void Function(String reportId, int vote) onVote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(zoneReportsProvider(zoneId));

    return reportsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: LoadingState(),
      ),
      error: (_, _) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16, horizontal: 14),
        child: Text(
          'שגיאה בטעינת הדיווחים',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ),
      data: (reports) {
        if (reports.isEmpty) {
          return const Padding(
            padding: EdgeInsets.fromLTRB(14, 8, 14, 16),
            child: Text(
              'אין דיווחים אחרונים באזור זה',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          );
        }
        return Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  'דיווחים אחרונים',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            for (final report in reports)
              ReportCard(
                report: report,
                onVote: (v) => onVote(report.id, v),
              ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }
}
