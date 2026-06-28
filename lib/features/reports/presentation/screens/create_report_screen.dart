import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../shared/domain/entities/location_entity.dart';
import '../../../../shared/domain/entities/zone_entity.dart';
import '../../../../shared/domain/entities/report_entity.dart';
import '../../../../shared/presentation/widgets/empty_state.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../locations/presentation/providers/locations_provider.dart';
import '../providers/reports_provider.dart';

/// Arguments for the create-report flow. Either field may be pre-selected.
class CreateReportArgs {
  final String? locationId;
  final String? zoneId;
  const CreateReportArgs({this.locationId, this.zoneId});
}

class CreateReportScreen extends ConsumerStatefulWidget {
  final CreateReportArgs? args;
  const CreateReportScreen({super.key, this.args});

  @override
  ConsumerState<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends ConsumerState<CreateReportScreen> {
  static const int _stepCount = 3;

  final _pageController = PageController();
  final _descController = TextEditingController();

  int _step = 0;

  // Step 1
  String? _locationId;
  String? _zoneId;
  String _locationQuery = '';

  void _selectLocation(String id) {
    setState(() {
      _locationId = id;
      _zoneId = null; // reset zone when location changes
    });
  }

  // Step 2
  ReportType? _type;
  int? _mpCount; // 1..5 (5 stored for "5+")

  // Step 3
  bool _isAnonymous = false;

  bool _submitting = false;
  bool _showSuccess = false;

  @override
  void initState() {
    super.initState();
    _locationId = widget.args?.locationId;
    _zoneId = widget.args?.zoneId;
  }

  @override
  void dispose() {
    _pageController.dispose();
    _descController.dispose();
    super.dispose();
  }

  // ---- Step validation -----------------------------------------------------

  bool get _canProceedStep1 => _locationId != null && _zoneId != null;

  bool get _canProceedStep2 {
    if (_type == null) return false;
    if (_type == ReportType.clean) return true;
    return _mpCount != null;
  }

  bool get _canProceedCurrent {
    switch (_step) {
      case 0:
        return _canProceedStep1;
      case 1:
        return _canProceedStep2;
      default:
        return true;
    }
  }

  void _goTo(int step) {
    setState(() => _step = step);
    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _next() {
    if (!_canProceedCurrent) return;
    if (_step < _stepCount - 1) {
      _goTo(_step + 1);
    }
  }

  void _back() {
    if (_step > 0) {
      _goTo(_step - 1);
    } else {
      context.pop();
    }
  }

  int get _pointsAwarded => _type == ReportType.clean ? 5 : 10;

  Future<void> _submit() async {
    if (_locationId == null || _zoneId == null || _type == null) return;
    setState(() => _submitting = true);

    final error = await ref.read(reportControllerProvider).create(
          CreateReportData(
            locationId: _locationId!,
            zoneId: _zoneId!,
            type: _type!,
            mpCount: _type == ReportType.clean ? null : _mpCount,
            description: _descController.text.trim().isEmpty
                ? null
                : _descController.text.trim(),
            isAnonymous: _isAnonymous,
          ),
        );

    if (!mounted) return;

    if (error == null) {
      setState(() => _showSuccess = true);
      await Future.delayed(const Duration(milliseconds: 1400));
      if (!mounted) return;
      context.pop();
    } else {
      setState(() => _submitting = false);
      context.showSnack(error, isError: true);
    }
  }

  // ---- Build ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('דיווח חדש'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_forward),
          onPressed: _submitting ? null : _back,
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _StepIndicator(current: _step, total: _stepCount),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildStep1(),
                    _buildStep2(),
                    _buildStep3(),
                  ],
                ),
              ),
              _buildNav(),
            ],
          ),
          if (_showSuccess) _SuccessOverlay(points: _pointsAwarded),
        ],
      ),
    );
  }

  // ---- Step 1: location + zone --------------------------------------------

  Widget _buildStep1() {
    final locationsAsync = ref.watch(allLocationsProvider);
    final subscribedIds = ref
            .watch(currentUserProvider)
            .valueOrNull
            ?.subscribedLocationIds ??
        const <String>[];

    return locationsAsync.when(
      loading: () => const LoadingState(),
      error: (e, _) => const ErrorStateWidget(message: 'שגיאה בטעינת המקומות'),
      data: (locations) {
        if (locations.isEmpty) {
          return const EmptyState(
            icon: Icons.location_off,
            title: 'אין מקומות זמינים',
            subtitle: 'נסה לבקש הוספת מקום חדש',
          );
        }

        // If a place is already chosen, jump straight to its zones.
        LocationEntity? selected;
        if (_locationId != null) {
          for (final l in locations) {
            if (l.id == _locationId) {
              selected = l;
              break;
            }
          }
        }
        if (selected != null) return _buildZoneSelection(selected);
        return _buildLocationPicker(locations, subscribedIds.toSet());
      },
    );
  }

  Widget _buildLocationPicker(
      List<LocationEntity> locations, Set<String> subSet) {
    final q = _locationQuery.trim();
    final filtered = q.isEmpty
        ? locations
        : locations
            .where((l) => l.name.contains(q) || l.city.contains(q))
            .toList();
    final mine = filtered.where((l) => subSet.contains(l.id)).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final others = filtered.where((l) => !subSet.contains(l.id)).toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    _LocationOption opt(LocationEntity loc) => _LocationOption(
          location: loc,
          selected: false,
          onTap: () => _selectLocation(loc.id),
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _StepTitle(
          icon: Icons.place,
          title: 'איפה ראית?',
          subtitle: 'בחר בסיס, תחנת רכבת או תחנה מרכזית',
        ),
        const SizedBox(height: 16),
        TextField(
          onChanged: (v) => setState(() => _locationQuery = v),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'חיפוש בסיס / תחנה / עיר...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: AppColors.surface,
            suffixIcon: q.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _locationQuery = ''),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Text(
              'לא נמצאו מקומות',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        if (mine.isNotEmpty) ...[
          Row(
            children: [
              const Icon(Icons.star, size: 15, color: AppColors.gold),
              const SizedBox(width: 6),
              _SectionLabel('המקומות שלי'),
            ],
          ),
          const SizedBox(height: 8),
          ...mine.map(opt),
          const SizedBox(height: 16),
        ],
        if (others.isNotEmpty) ...[
          _SectionLabel(mine.isEmpty ? 'מקום' : 'כל המקומות'),
          const SizedBox(height: 8),
          ...others.map(opt),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildZoneSelection(LocationEntity loc) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _StepTitle(
          icon: Icons.pin_drop,
          title: 'באיזה אזור?',
          subtitle: 'בחר את האזור שבו ראית',
        ),
        const SizedBox(height: 16),
        // Selected place card + change button.
        Material(
          color: AppColors.primary.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(
              children: [
                Icon(_LocationOption._typeIcon(loc.type),
                    color: AppColors.primaryLight),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(loc.name,
                          style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700)),
                      Text('${loc.typeLabel} · ${loc.city}',
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _locationId = null;
                    _zoneId = null;
                  }),
                  child: const Text('שנה'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        _SectionLabel('אזור'),
        const SizedBox(height: 8),
        _ZonePicker(
          locationId: loc.id,
          selectedZoneId: _zoneId,
          onSelected: (id) => setState(() => _zoneId = id),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  // ---- Step 2: type + count -----------------------------------------------

  Widget _buildStep2() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _StepTitle(
          icon: Icons.report,
          title: 'מה ראית?',
          subtitle: 'בחר סוג דיווח',
        ),
        const SizedBox(height: 16),
        _TypeCard(
          label: 'מ"צ',
          icon: Icons.local_police,
          color: AppColors.statusActive,
          selected: _type == ReportType.mp,
          onTap: () => setState(() {
            _type = ReportType.mp;
            _mpCount ??= 1;
          }),
        ),
        const SizedBox(height: 12),
        _TypeCard(
          label: 'רס"ר',
          icon: Icons.star,
          color: AppColors.gold,
          selected: _type == ReportType.rsr,
          onTap: () => setState(() {
            _type = ReportType.rsr;
            _mpCount ??= 1;
          }),
        ),
        const SizedBox(height: 12),
        _TypeCard(
          label: 'נקי',
          icon: Icons.check_circle,
          color: AppColors.statusClean,
          selected: _type == ReportType.clean,
          onTap: () => setState(() {
            _type = ReportType.clean;
            _mpCount = null;
          }),
        ),
        if (_type == ReportType.mp || _type == ReportType.rsr) ...[
          const SizedBox(height: 28),
          _SectionLabel('כמה ראית?'),
          const SizedBox(height: 12),
          _CountPicker(
            value: _mpCount ?? 1,
            onChanged: (v) => setState(() => _mpCount = v),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  // ---- Step 3: details + submit -------------------------------------------

  Widget _buildStep3() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _StepTitle(
          icon: Icons.edit_note,
          title: 'פרטים נוספים',
          subtitle: 'עזור לאחרים עם תיאור מדויק',
        ),
        const SizedBox(height: 20),
        _ReviewSummary(
          locationId: _locationId,
          zoneId: _zoneId,
          type: _type,
          mpCount: _mpCount,
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _descController,
          maxLines: 3,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            hintText: 'תיאור (לא חובה) — איפה בדיוק, מה הם עוצרים...',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.divider),
          ),
          child: SwitchListTile(
            value: _isAnonymous,
            onChanged: (v) => setState(() => _isAnonymous = v),
            activeThumbColor: AppColors.primaryLight,
            title: const Text('דיווח אנונימי'),
            subtitle: const Text(
              'השם שלך לא יוצג ליד הדיווח',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            secondary: const Icon(Icons.visibility_off,
                color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          height: 56,
          child: ElevatedButton.icon(
            onPressed: _submitting ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusClean,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.black,
                    ),
                  )
                : const Icon(Icons.send),
            label: Text(
              _submitting ? 'שולח...' : 'שלח דיווח',
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  // ---- Bottom nav ----------------------------------------------------------

  Widget _buildNav() {
    final isLast = _step == _stepCount - 1;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          if (_step > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: _submitting ? null : _back,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: AppColors.divider),
                  foregroundColor: AppColors.textPrimary,
                ),
                child: const Text('חזרה'),
              ),
            ),
          if (_step > 0) const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: isLast
                ? const SizedBox.shrink()
                : ElevatedButton(
                    onPressed: _canProceedCurrent ? _next : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: AppColors.primary,
                    ),
                    child: const Text('הבא'),
                  ),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// Sub-widgets
// ===========================================================================

class _StepIndicator extends StatelessWidget {
  final int current;
  final int total;
  const _StepIndicator({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: List.generate(total, (i) {
          final active = i <= current;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: i == total - 1 ? 0 : 6),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                height: 6,
                decoration: BoxDecoration(
                  color: active ? AppColors.primaryLight : AppColors.divider,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _StepTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _StepTitle({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primaryLight),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _LocationOption extends StatelessWidget {
  final LocationEntity location;
  final bool selected;
  final VoidCallback onTap;
  const _LocationOption({
    required this.location,
    required this.selected,
    required this.onTap,
  });

  static IconData _typeIcon(LocationType t) {
    switch (t) {
      case LocationType.base:
        return Icons.shield;
      case LocationType.trainStation:
        return Icons.train;
      case LocationType.busStation:
        return Icons.directions_bus;
      case LocationType.other:
        return Icons.place;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppColors.primary.withValues(alpha: 0.18) : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? AppColors.primaryLight : AppColors.divider,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color:
                      selected ? AppColors.primaryLight : AppColors.textSecondary,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(_typeIcon(location.type),
                      size: 20, color: AppColors.primaryLight),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        location.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${location.typeLabel} · ${location.city}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ZonePicker extends ConsumerWidget {
  final String locationId;
  final String? selectedZoneId;
  final ValueChanged<String> onSelected;
  const _ZonePicker({
    required this.locationId,
    required this.selectedZoneId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zonesAsync = ref.watch(zonesProvider(locationId));

    return zonesAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => const Text(
        'שגיאה בטעינת האזורים',
        style: TextStyle(color: AppColors.statusActive),
      ),
      data: (zones) {
        if (zones.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.gold, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'אין אזורים במקום הזה. ניתן להוסיף אזור במסך המקום.',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 13),
                  ),
                ),
              ],
            ),
          );
        }

        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: zones.map((z) {
            final selected = z.id == selectedZoneId;
            return _ZoneChip(
              zone: z,
              selected: selected,
              onTap: () => onSelected(z.id),
            );
          }).toList(),
        );
      },
    );
  }
}

class _ZoneChip extends StatelessWidget {
  final ZoneEntity zone;
  final bool selected;
  final VoidCallback onTap;
  const _ZoneChip({
    required this.zone,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.25)
              : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? AppColors.primaryLight : AppColors.divider,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Text(
          zone.name,
          style: TextStyle(
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _TypeCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.18)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? color : AppColors.divider,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: selected ? AppColors.textPrimary : AppColors.textSecondary,
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check_circle, color: color, size: 26),
          ],
        ),
      ),
    );
  }
}

class _CountPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const _CountPicker({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(5, (i) {
        final n = i + 1;
        final isFivePlus = n == 5;
        final selected = value == n;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: i == 4 ? 0 : 8),
            child: InkWell(
              onTap: () => onChanged(n),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.22)
                      : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? AppColors.primaryLight : AppColors.divider,
                    width: selected ? 1.8 : 1,
                  ),
                ),
                child: Text(
                  isFivePlus ? '5+' : '$n',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _ReviewSummary extends ConsumerWidget {
  final String? locationId;
  final String? zoneId;
  final ReportType? type;
  final int? mpCount;
  const _ReviewSummary({
    required this.locationId,
    required this.zoneId,
    required this.type,
    required this.mpCount,
  });

  String _typeLabel(ReportType t) {
    switch (t) {
      case ReportType.mp:
        return 'מ"צ';
      case ReportType.rsr:
        return 'רס"ר';
      case ReportType.clean:
        return 'נקי';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locName = locationId == null
        ? null
        : ref.watch(locationProvider(locationId!)).valueOrNull?.name;

    String? zoneName;
    if (locationId != null && zoneId != null) {
      final zones = ref.watch(zonesProvider(locationId!)).valueOrNull;
      zoneName = zones
          ?.where((z) => z.id == zoneId)
          .map((z) => z.name)
          .cast<String?>()
          .firstWhere((_) => true, orElse: () => null);
    }

    final countSuffix = (type == ReportType.mp || type == ReportType.rsr) &&
            mpCount != null
        ? (mpCount == 5 ? ' · 5+' : ' · $mpCount')
        : '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _summaryRow(Icons.place, locName ?? '—'),
          if (zoneName != null) ...[
            const SizedBox(height: 8),
            _summaryRow(Icons.crop_free, zoneName),
          ],
          if (type != null) ...[
            const SizedBox(height: 8),
            _summaryRow(Icons.report, '${_typeLabel(type!)}$countSuffix'),
          ],
        ],
      ),
    );
  }

  Widget _summaryRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _SuccessOverlay extends StatelessWidget {
  final int points;
  const _SuccessOverlay({required this.points});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: AppColors.background.withValues(alpha: 0.92),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: AppColors.statusClean.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                color: AppColors.statusClean,
                size: 76,
              ),
            )
                .animate()
                .scale(
                  duration: 420.ms,
                  curve: Curves.elasticOut,
                  begin: const Offset(0.2, 0.2),
                  end: const Offset(1, 1),
                ),
            const SizedBox(height: 24),
            const Text(
              'הדיווח נשלח!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ).animate().fadeIn(delay: 180.ms, duration: 320.ms),
            const SizedBox(height: 10),
            Text(
              '+$points נקודות!',
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: AppColors.gold,
              ),
            )
                .animate()
                .fadeIn(delay: 300.ms, duration: 320.ms)
                .slideY(begin: 0.4, end: 0, delay: 300.ms, curve: Curves.easeOut),
          ],
        ),
      ),
    );
  }
}
