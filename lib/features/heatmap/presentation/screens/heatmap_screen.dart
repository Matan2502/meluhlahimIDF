import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/domain/entities/heatmap_entity.dart';
import '../../../../shared/presentation/widgets/empty_state.dart';
import '../providers/heatmap_provider.dart';

class HeatmapScreen extends ConsumerWidget {
  const HeatmapScreen({super.key, required this.locationId});

  final String locationId;

  static const _weekdayLabels = ['א׳', 'ב׳', 'ג׳', 'ד׳', 'ה׳', 'ו׳', 'ש׳'];
  static const double _cellSize = 16;
  static const double _cellGap = 3;
  static const double _labelColumnWidth = 32;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heatmapAsync = ref.watch(heatmapProvider(locationId));

    return Scaffold(
      appBar: AppBar(title: const Text('מתי הכי פעיל')),
      body: heatmapAsync.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorStateWidget(
          message: 'שגיאה בטעינת הנתונים',
          onRetry: () => ref.invalidate(heatmapProvider(locationId)),
        ),
        data: (heatmap) {
          if (heatmap == null || heatmap.slots.isEmpty) {
            return const EmptyState(
              icon: Icons.bar_chart,
              title: 'אין עדיין מספיק נתונים',
              subtitle: 'ככל שידווחו יותר, נדע מתי הכי פעיל כאן',
            );
          }
          return _HeatmapBody(heatmap: heatmap);
        },
      ),
    );
  }
}

class _HeatmapBody extends StatelessWidget {
  const _HeatmapBody({required this.heatmap});

  final HeatmapEntity heatmap;

  @override
  Widget build(BuildContext context) {
    // Lookup map keyed by weekday*24+hour for O(1) cell resolution.
    final slotByKey = <int, HeatmapSlot>{
      for (final s in heatmap.slots) s.weekday * 24 + s.hour: s,
    };

    // Busiest slot for the textual insight.
    HeatmapSlot busiest = heatmap.slots.first;
    for (final s in heatmap.slots) {
      if (s.avgReportsCount > busiest.avgReportsCount) busiest = s;
    }

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _InsightCard(busiest: busiest),
            const SizedBox(height: 20),
            _Grid(slotByKey: slotByKey, heatmap: heatmap),
            const SizedBox(height: 16),
            const _Legend(),
          ],
        ).animate().fadeIn(duration: 300.ms),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.slotByKey, required this.heatmap});

  final Map<int, HeatmapSlot> slotByKey;
  final HeatmapEntity heatmap;

  Color _cellColor(int weekday, int hour) {
    final slot = slotByKey[weekday * 24 + hour];
    if (slot == null) return AppColors.surfaceVariant;
    final t = heatmap.normalizedValue(slot);
    return Color.lerp(
          AppColors.surfaceVariant,
          AppColors.statusActive,
          t,
        ) ??
        AppColors.surfaceVariant;
  }

  @override
  Widget build(BuildContext context) {
    const double step = HeatmapScreen._cellSize + HeatmapScreen._cellGap;

    // Hour labels row (every 3 hours).
    final hourLabels = Row(
      children: [
        const SizedBox(width: HeatmapScreen._labelColumnWidth),
        for (int hour = 0; hour < 24; hour++)
          SizedBox(
            width: step,
            child: hour % 3 == 0
                ? Text(
                    '$hour',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
      ],
    );

    final dayRows = Column(
      children: [
        for (int weekday = 0; weekday < 7; weekday++)
          Padding(
            padding: const EdgeInsets.only(bottom: HeatmapScreen._cellGap),
            child: Row(
              children: [
                SizedBox(
                  width: HeatmapScreen._labelColumnWidth,
                  child: Text(
                    HeatmapScreen._weekdayLabels[weekday],
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                for (int hour = 0; hour < 24; hour++)
                  Padding(
                    padding: const EdgeInsets.only(right: HeatmapScreen._cellGap),
                    child: Container(
                      width: HeatmapScreen._cellSize,
                      height: HeatmapScreen._cellSize,
                      decoration: BoxDecoration(
                        color: _cellColor(weekday, hour),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          hourLabels,
          const SizedBox(height: 6),
          dayRows,
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'פחות פעיל',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 8),
        Container(
          width: 90,
          height: 12,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            gradient: const LinearGradient(
              colors: [AppColors.surfaceVariant, AppColors.statusActive],
            ),
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'יותר פעיל',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.busiest});

  final HeatmapSlot busiest;

  @override
  Widget build(BuildContext context) {
    final hour = busiest.hour.toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.statusActive.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.statusActive.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.local_fire_department,
              color: AppColors.statusActive,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'השעה הכי פעילה',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${busiest.weekdayLabel} בשעה $hour:00',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
