import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_constants.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../shared/domain/entities/location_entity.dart';
import '../../../../shared/domain/entities/report_entity.dart';
import '../../../../shared/domain/entities/user_entity.dart';
import '../../../../shared/presentation/widgets/empty_state.dart';
import '../../../../shared/presentation/widgets/status_dot.dart';
import '../../../../shared/presentation/widgets/verified_badge.dart';
import '../../../../core/di/providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/admin_provider.dart';

class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);

    return userAsync.when(
      loading: () => const Scaffold(body: LoadingState()),
      error: (e, _) => const Scaffold(body: Center(child: Text('אין הרשאה'))),
      data: (user) {
        if (user == null) {
          return const Scaffold(body: Center(child: Text('אין הרשאה')));
        }
        final isAdminAsync = ref.watch(isAdminProvider(user.uid));
        return isAdminAsync.when(
          loading: () => const Scaffold(body: LoadingState()),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: const Text('ניהול')),
            body: const ErrorStateWidget(message: 'שגיאה בבדיקת הרשאות'),
          ),
          data: (isAdmin) {
            if (!isAdmin) {
              return Scaffold(
                appBar: AppBar(title: const Text('ניהול')),
                body: const EmptyState(icon: Icons.lock, title: 'אזור מנהלים בלבד'),
              );
            }
            return const _AdminBody();
          },
        );
      },
    );
  }
}

// ===========================================================================
// Shell with tabs
// ===========================================================================

class _AdminBody extends ConsumerWidget {
  const _AdminBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ניהול'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.dashboard_outlined), text: 'כללי'),
              Tab(icon: Icon(Icons.people_alt_outlined), text: 'משתמשים'),
              Tab(icon: Icon(Icons.location_city_outlined), text: 'מקומות'),
              Tab(icon: Icon(Icons.report_outlined), text: 'דיווחים'),
            ],
            labelColor: AppColors.primaryLight,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primaryLight,
            labelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
        body: const TabBarView(
          children: [
            _DashboardTab(),
            _UsersTab(),
            _LocationsTab(),
            _ReportsTab(),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// Tab 1 — Dashboard (existing content)
// ===========================================================================

class _DashboardTab extends ConsumerWidget {
  const _DashboardTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async => ref.invalidate(adminStatsProvider),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: context.isWide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Expanded(flex: 2, child: _DashboardSection()),
                  SizedBox(width: 24),
                  Expanded(flex: 3, child: _RequestsSection()),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: const [
                  _DashboardSection(),
                  SizedBox(height: 24),
                  _RequestsSection(),
                ],
              ),
      ),
    );
  }
}

class _DashboardSection extends ConsumerWidget {
  const _DashboardSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminStatsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('לוח בקרה'),
        const SizedBox(height: 12),
        statsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorStateWidget(
            message: 'שגיאה בטעינת הנתונים',
            onRetry: () => ref.invalidate(adminStatsProvider),
          ),
          data: (stats) => Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _StatCard(icon: Icons.location_city, label: 'בסיסים', value: stats.totalLocations, color: AppColors.primaryLight),
              _StatCard(icon: Icons.pending_actions, label: 'בקשות ממתינות', value: stats.pendingRequests, color: AppColors.gold),
              _StatCard(icon: Icons.people_alt, label: 'משתמשים', value: stats.totalUsers, color: AppColors.statusClean),
            ].map((c) => SizedBox(width: context.isWide ? 160 : double.infinity, child: c)).toList(),
          ).animate().fadeIn(duration: 300.ms),
        ),
      ],
    );
  }
}

class _RequestsSection extends ConsumerWidget {
  const _RequestsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(pendingRequestsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('בקשות בסיסים ממתינות'),
        const SizedBox(height: 12),
        requestsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorStateWidget(
            message: 'שגיאה בטעינת הבקשות',
            onRetry: () => ref.invalidate(pendingRequestsProvider),
          ),
          data: (requests) {
            if (requests.isEmpty) {
              return const Text('אין בקשות ממתינות',
                  style: TextStyle(color: AppColors.textSecondary));
            }
            return Column(
              children: [
                for (final item in requests)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _RequestCard(item: item),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _RequestCard extends ConsumerStatefulWidget {
  final LocationRequestItem item;
  const _RequestCard({required this.item});

  @override
  ConsumerState<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends ConsumerState<_RequestCard> {
  bool _busy = false;

  Future<void> _handle({required bool approve}) async {
    setState(() => _busy = true);
    final controller = ref.read(adminControllerProvider);
    final error = approve
        ? await controller.approve(widget.item.id)
        : await controller.reject(widget.item.id);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      context.showSnack(error, isError: true);
    } else {
      context.showSnack(approve ? 'הבקשה אושרה' : 'הבקשה נדחתה');
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(item.name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              _TypeChip(type: item.type),
            ]),
            const SizedBox(height: 6),
            Text(item.city, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
            if (item.notes != null && item.notes!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(item.notes!, style: const TextStyle(fontSize: 13)),
              ),
            ],
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : () => _handle(approve: true),
                  icon: _busy
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check, size: 18),
                  label: const Text('אשר'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.statusClean,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 44),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _handle(approve: false),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('דחה'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.statusActive,
                    minimumSize: const Size(0, 44),
                    side: const BorderSide(color: AppColors.statusActive),
                  ),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// Tab 2 — Users
// ===========================================================================

class _UsersTab extends ConsumerStatefulWidget {
  const _UsersTab();

  @override
  ConsumerState<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends ConsumerState<_UsersTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(allUsersProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              hintText: 'חיפוש לפי שם / אימייל...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _query = ''),
                    )
                  : null,
            ),
          ),
        ),
        Expanded(
          child: usersAsync.when(
            loading: () => const LoadingState(),
            error: (e, _) => ErrorStateWidget(
              message: 'שגיאה בטעינת המשתמשים',
              onRetry: () => ref.invalidate(allUsersProvider),
            ),
            data: (users) {
              final filtered = _query.isEmpty
                  ? users
                  : users
                      .where((u) =>
                          u.username.contains(_query) ||
                          u.email.contains(_query))
                      .toList();
              if (filtered.isEmpty) {
                return const EmptyState(icon: Icons.person_off, title: 'לא נמצאו משתמשים');
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                itemCount: filtered.length,
                itemBuilder: (_, i) => _UserCard(user: filtered[i]),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _UserCard extends ConsumerWidget {
  final UserEntity user;
  const _UserCard({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showEditDialog(context, ref),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.25),
                child: Text(
                  user.username.isNotEmpty ? user.username[0].toUpperCase() : '?',
                  style: const TextStyle(
                      color: AppColors.primaryLight, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(user.username,
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis),
                        ),
                        if (user.isVerifiedReporter) ...[
                          const SizedBox(width: 6),
                          const VerifiedBadge(size: 14),
                        ],
                      ],
                    ),
                    Text(user.email,
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 12),
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _MiniChip('${user.points} נק׳', AppColors.gold),
                        _MiniChip(user.displayRank, AppColors.primaryLight),
                        _MiniChip('${user.totalReports} דיווחים', AppColors.textSecondary),
                        _MiniChip(
                            '${(user.accuracy * 100).toStringAsFixed(0)}% דיוק',
                            user.accuracy >= 0.7
                                ? AppColors.statusClean
                                : AppColors.statusActive),
                      ],
                    ),
                  ],
                ),
              ),
              if (user.lastActiveAt != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: Text(
                    timeago.format(user.lastActiveAt!, locale: 'he'),
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 11),
                    textAlign: TextAlign.end,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditDialog(BuildContext context, WidgetRef ref) async {
    final usernameCtrl = TextEditingController(text: user.username);
    final pointsCtrl = TextEditingController(text: '${user.points}');

    await showDialog(
      context: context,
      builder: (ctx) {
        var saving = false;
        return StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: Text('עריכת ${user.username}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: usernameCtrl,
                    enabled: !saving,
                    decoration: const InputDecoration(labelText: 'שם משתמש'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pointsCtrl,
                    enabled: !saving,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'נקודות'),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              setState(() => saving = true);
                              final ctrl = ref.read(adminControllerProvider);
                              final error = user.isVerifiedReporter
                                  ? await ctrl.revokeVerified(user.uid)
                                  : await ctrl.grantVerified(user.uid);
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              if (!context.mounted) return;
                              context.showSnack(
                                  error ??
                                      (user.isVerifiedReporter
                                          ? 'תג הוסר'
                                          : 'תג הוענק'),
                                  isError: error != null);
                            },
                      icon: Icon(
                        user.isVerifiedReporter
                            ? Icons.remove_circle_outline
                            : Icons.verified_outlined,
                        size: 18,
                      ),
                      label: Text(
                          user.isVerifiedReporter ? 'הסר תג מאומת' : 'הענק תג מאומת'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: user.isVerifiedReporter
                            ? AppColors.statusActive
                            : AppColors.statusClean,
                        side: BorderSide(
                          color: user.isVerifiedReporter
                              ? AppColors.statusActive
                              : AppColors.statusClean,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx),
                child: const Text('ביטול'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        final name = usernameCtrl.text.trim();
                        final pts = int.tryParse(pointsCtrl.text.trim());
                        if (name.isEmpty) {
                          if (ctx.mounted) {
                            context.showSnack('שם לא יכול להיות ריק',
                                isError: true);
                          }
                          return;
                        }
                        setState(() => saving = true);
                        final fields = <String, dynamic>{
                          'username': name,
                          if (pts != null) 'points': pts,
                          if (pts != null)
                            'displayRank': AppConstants.rankForPoints(pts),
                        };
                        final error = await ref
                            .read(adminControllerProvider)
                            .editUser(user.uid, fields);
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        if (!context.mounted) return;
                        context.showSnack(error ?? 'נשמר',
                            isError: error != null);
                      },
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('שמור'),
              ),
            ],
          ),
        );
      },
    );

    usernameCtrl.dispose();
    pointsCtrl.dispose();
  }
}

// ===========================================================================
// Tab 3 — Locations
// ===========================================================================

class _LocationsTab extends ConsumerWidget {
  const _LocationsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locsAsync = ref.watch(allLocationsAdminProvider);

    return locsAsync.when(
      loading: () => const LoadingState(),
      error: (e, _) => ErrorStateWidget(
        message: 'שגיאה בטעינת המקומות',
        onRetry: () => ref.invalidate(allLocationsAdminProvider),
      ),
      data: (locations) => Stack(
        children: [
          locations.isEmpty
              ? const EmptyState(
                  icon: Icons.location_off, title: 'אין מקומות')
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                  itemCount: locations.length,
                  itemBuilder: (_, i) =>
                      _LocationAdminCard(location: locations[i]),
                ),
          Positioned(
            bottom: 20,
            left: 20,
            child: FloatingActionButton.extended(
              heroTag: 'add_location',
              onPressed: () => _showAddDialog(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('הוסף מקום'),
              backgroundColor: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddDialog(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    final cityCtrl = TextEditingController();
    final latCtrl = TextEditingController();
    final lngCtrl = TextEditingController();
    String selectedType = 'base';

    await showDialog(
      context: context,
      builder: (ctx) {
        var saving = false;
        return StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text('הוספת מקום חדש'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    enabled: !saving,
                    decoration: const InputDecoration(labelText: 'שם *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: cityCtrl,
                    enabled: !saving,
                    decoration: const InputDecoration(labelText: 'עיר *'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: selectedType,
                    dropdownColor: AppColors.surface,
                    decoration: const InputDecoration(labelText: 'סוג'),
                    items: const [
                      DropdownMenuItem(value: 'base', child: Text('בסיס')),
                      DropdownMenuItem(value: 'trainStation', child: Text('תחנת רכבת')),
                      DropdownMenuItem(value: 'busStation', child: Text('תחנה מרכזית')),
                      DropdownMenuItem(value: 'other', child: Text('אחר')),
                    ],
                    onChanged: saving ? null : (v) => setState(() => selectedType = v!),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: latCtrl,
                          enabled: !saving,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                          decoration: const InputDecoration(labelText: 'קו רוחב'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: lngCtrl,
                          enabled: !saving,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                          decoration: const InputDecoration(labelText: 'קו אורך'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx),
                child: const Text('ביטול'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        final name = nameCtrl.text.trim();
                        final city = cityCtrl.text.trim();
                        if (name.isEmpty || city.isEmpty) {
                          if (ctx.mounted) {
                            context.showSnack('שם ועיר הם שדות חובה',
                                isError: true);
                          }
                          return;
                        }
                        setState(() => saving = true);
                        final error = await ref
                            .read(adminControllerProvider)
                            .addLocation(
                              name: name,
                              type: selectedType,
                              city: city,
                              lat: double.tryParse(latCtrl.text),
                              lng: double.tryParse(lngCtrl.text),
                            );
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        if (!context.mounted) return;
                        context.showSnack(error ?? 'המקום נוסף',
                            isError: error != null);
                      },
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('הוסף'),
              ),
            ],
          ),
        );
      },
    );

    nameCtrl.dispose();
    cityCtrl.dispose();
    latCtrl.dispose();
    lngCtrl.dispose();
  }
}

class _LocationAdminCard extends ConsumerStatefulWidget {
  final LocationEntity location;
  const _LocationAdminCard({required this.location});

  @override
  ConsumerState<_LocationAdminCard> createState() => _LocationAdminCardState();
}

class _LocationAdminCardState extends ConsumerState<_LocationAdminCard> {
  bool _toggling = false;

  @override
  Widget build(BuildContext context) {
    final loc = widget.location;
    return Opacity(
      opacity: loc.isActive ? 1.0 : 0.5,
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
          child: Row(
            children: [
              StatusDot(status: loc.status, size: 10, pulse: false),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(loc.name,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    Text(
                      '${loc.typeLabel} · ${loc.city} · ${loc.zonesCount} אזורים · ${loc.subscribersCount} מנויים',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'ערוך',
                icon: const Icon(Icons.edit_outlined,
                    size: 20, color: AppColors.textSecondary),
                onPressed: () => _showEditDialog(context),
              ),
              Switch(
                value: loc.isActive,
                activeColor: AppColors.statusClean,
                onChanged: _toggling
                    ? null
                    : (v) async {
                        setState(() => _toggling = true);
                        final error = await ref
                            .read(adminControllerProvider)
                            .toggleLocationActive(loc.id,
                                currentlyActive: loc.isActive);
                        if (!mounted) return;
                        setState(() => _toggling = false);
                        if (error != null && context.mounted) {
                          context.showSnack(error, isError: true);
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditDialog(BuildContext context) async {
    final loc = widget.location;
    final nameCtrl = TextEditingController(text: loc.name);
    final cityCtrl = TextEditingController(text: loc.city);
    final latCtrl = TextEditingController(text: loc.lat?.toString() ?? '');
    final lngCtrl = TextEditingController(text: loc.lng?.toString() ?? '');
    String selectedType = loc.type.name;

    await showDialog(
      context: context,
      builder: (ctx) {
        var saving = false;
        return StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: Text('עריכת ${loc.name}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    enabled: !saving,
                    decoration: const InputDecoration(labelText: 'שם'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: cityCtrl,
                    enabled: !saving,
                    decoration: const InputDecoration(labelText: 'עיר'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: selectedType,
                    dropdownColor: AppColors.surface,
                    decoration: const InputDecoration(labelText: 'סוג'),
                    items: const [
                      DropdownMenuItem(value: 'base', child: Text('בסיס')),
                      DropdownMenuItem(value: 'trainStation', child: Text('תחנת רכבת')),
                      DropdownMenuItem(value: 'busStation', child: Text('תחנה מרכזית')),
                      DropdownMenuItem(value: 'other', child: Text('אחר')),
                    ],
                    onChanged: saving ? null : (v) => setState(() => selectedType = v!),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: latCtrl,
                          enabled: !saving,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                          decoration: const InputDecoration(labelText: 'קו רוחב'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: lngCtrl,
                          enabled: !saving,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                          decoration: const InputDecoration(labelText: 'קו אורך'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx),
                child: const Text('ביטול'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        final name = nameCtrl.text.trim();
                        final city = cityCtrl.text.trim();
                        if (name.isEmpty || city.isEmpty) {
                          if (ctx.mounted) {
                            context.showSnack('שם ועיר הם שדות חובה',
                                isError: true);
                          }
                          return;
                        }
                        setState(() => saving = true);
                        final fields = <String, dynamic>{
                          'name': name,
                          'city': city,
                          'type': selectedType,
                          if (latCtrl.text.trim().isNotEmpty)
                            'lat': double.tryParse(latCtrl.text.trim()),
                          if (lngCtrl.text.trim().isNotEmpty)
                            'lng': double.tryParse(lngCtrl.text.trim()),
                        };
                        final error = await ref
                            .read(adminControllerProvider)
                            .updateLocation(loc.id, fields);
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        if (!context.mounted) return;
                        context.showSnack(error ?? 'נשמר',
                            isError: error != null);
                      },
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('שמור'),
              ),
            ],
          ),
        );
      },
    );

    nameCtrl.dispose();
    cityCtrl.dispose();
    latCtrl.dispose();
    lngCtrl.dispose();
  }
}

// ===========================================================================
// Tab 4 — Reports
// ===========================================================================

class _ReportsTab extends ConsumerWidget {
  const _ReportsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(recentReportsAdminProvider);

    return reportsAsync.when(
      loading: () => const LoadingState(),
      error: (e, _) => ErrorStateWidget(
        message: 'שגיאה בטעינת הדיווחים',
        onRetry: () => ref.invalidate(recentReportsAdminProvider),
      ),
      data: (reports) {
        if (reports.isEmpty) {
          return const EmptyState(
              icon: Icons.report_off, title: 'אין דיווחים');
        }
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async => ref.invalidate(recentReportsAdminProvider),
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: reports.length,
            itemBuilder: (_, i) => _ReportAdminCard(report: reports[i]),
          ),
        );
      },
    );
  }
}

class _ReportAdminCard extends ConsumerStatefulWidget {
  final ReportEntity report;
  const _ReportAdminCard({required this.report});

  @override
  ConsumerState<_ReportAdminCard> createState() => _ReportAdminCardState();
}

class _ReportAdminCardState extends ConsumerState<_ReportAdminCard> {
  bool _deleting = false;

  Color get _typeColor {
    switch (widget.report.type) {
      case ReportType.mp:
        return AppColors.statusActive;
      case ReportType.rsr:
        return AppColors.gold;
      case ReportType.clean:
        return AppColors.statusClean;
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final isExpired = r.status != ReportStatus.active;

    return Opacity(
      opacity: isExpired ? 0.5 : 1.0,
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _typeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    r.typeLabel,
                    style: TextStyle(
                      color: _typeColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.isAnonymous ? 'אנונימי' : r.username,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'loc:${r.locationId.substring(0, r.locationId.length.clamp(0, 8))}',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 11),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _MiniChip('👍 ${r.upvotes}', AppColors.statusClean),
                        _MiniChip('👎 ${r.downvotes}', AppColors.statusActive),
                        _MiniChip('${r.confidence}%', AppColors.textSecondary),
                        _MiniChip(
                          isExpired ? 'פג תוקף' : 'פעיל',
                          isExpired
                              ? AppColors.statusUnknown
                              : AppColors.statusClean,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    timeago.format(r.createdAt, locale: 'he'),
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 11),
                  ),
                  const SizedBox(height: 4),
                  if (!isExpired)
                    IconButton(
                      tooltip: 'בטל דיווח',
                      icon: _deleting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.delete_outline,
                              color: AppColors.statusActive, size: 20),
                      onPressed:
                          _deleting ? null : () => _confirmDelete(context),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('ביטול דיווח'),
        content: const Text('האם לבטל את הדיווח הזה?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('ביטול'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style:
                FilledButton.styleFrom(backgroundColor: AppColors.statusActive),
            child: const Text('בטל דיווח'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    final error =
        await ref.read(adminControllerProvider).deleteReport(widget.report.id);
    if (!mounted) return;
    setState(() => _deleting = false);
    if (error != null) {
      context.showSnack(error, isError: true);
    } else {
      ref.invalidate(recentReportsAdminProvider);
      context.showSnack('הדיווח בוטל');
    }
  }
}

// ===========================================================================
// Shared sub-widgets
// ===========================================================================

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final Color color;
  const _StatCard(
      {required this.icon,
      required this.label,
      required this.value,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$value',
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w700)),
                  Text(label,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String type;
  const _TypeChip({required this.type});

  String get _label {
    switch (type) {
      case 'base':
        return 'בסיס';
      case 'trainStation':
        return 'תחנת רכבת';
      case 'busStation':
        return 'תחנת אוטובוס';
      default:
        return 'אחר';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(_label,
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.primaryLight)),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String text;
  final Color color;
  const _MiniChip(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary));
}
