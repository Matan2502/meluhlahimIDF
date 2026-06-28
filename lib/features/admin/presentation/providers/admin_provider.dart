import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../../../shared/domain/entities/location_entity.dart';
import '../../../../shared/domain/entities/report_entity.dart';
import '../../../../shared/domain/entities/user_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class LocationRequestItem {
  final String id;
  final String name;
  final String type;
  final String city;
  final String? notes;
  const LocationRequestItem({
    required this.id,
    required this.name,
    required this.type,
    required this.city,
    this.notes,
  });
}

/// Pending location requests for the admin queue.
final pendingRequestsProvider = StreamProvider<List<LocationRequestItem>>((ref) {
  final db = ref.watch(firestoreProvider);
  return db
      .collection('locationRequests')
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((s) => s.docs.map((d) {
            final data = d.data();
            return LocationRequestItem(
              id: d.id,
              name: data['name'] ?? '',
              type: data['type'] ?? 'other',
              city: data['city'] ?? '',
              notes: data['notes'],
            );
          }).toList());
});

/// Simple dashboard counters.
final adminStatsProvider =
    FutureProvider<({int totalLocations, int pendingRequests, int totalUsers})>(
        (ref) async {
  final db = ref.watch(firestoreProvider);
  final locs = await db.collection('locations').count().get();
  final reqs = await db
      .collection('locationRequests')
      .where('status', isEqualTo: 'pending')
      .count()
      .get();
  final users = await db.collection('users').count().get();
  return (
    totalLocations: locs.count ?? 0,
    pendingRequests: reqs.count ?? 0,
    totalUsers: users.count ?? 0,
  );
});

/// All users ordered by points (admin view).
final allUsersProvider = StreamProvider<List<UserEntity>>((ref) {
  return ref.watch(userRepositoryProvider).watchAllUsers();
});

/// All locations including inactive (admin view).
final allLocationsAdminProvider = StreamProvider<List<LocationEntity>>((ref) {
  return ref.watch(locationRepositoryProvider).watchAllLocationsAdmin();
});

/// 50 most recent reports (admin view).
final recentReportsAdminProvider = FutureProvider<List<ReportEntity>>((ref) async {
  final result =
      await ref.watch(reportRepositoryProvider).getRecentReports(limit: 50);
  return result.fold((_) => [], (list) => list);
});

class AdminController {
  final Ref _ref;
  AdminController(this._ref);

  String? get _adminUid => _ref.read(authStateProvider).valueOrNull?.uid;

  Future<String?> approve(String requestId) async {
    final uid = _adminUid;
    if (uid == null) return 'לא מחובר';
    final result = await _ref
        .read(locationRepositoryProvider)
        .approveLocationRequest(requestId, uid);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> reject(String requestId) async {
    final uid = _adminUid;
    if (uid == null) return 'לא מחובר';
    final result = await _ref
        .read(locationRepositoryProvider)
        .rejectLocationRequest(requestId, uid);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> deleteReport(String reportId) async {
    final uid = _adminUid;
    if (uid == null) return 'לא מחובר';
    final result =
        await _ref.read(reportRepositoryProvider).deleteReport(reportId, uid);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> grantVerified(String uid) async {
    if (_adminUid == null) return 'לא מחובר';
    final result = await _ref
        .read(userRepositoryProvider)
        .grantVerifiedBadge(uid, _adminUid!);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> revokeVerified(String uid) async {
    if (_adminUid == null) return 'לא מחובר';
    final result = await _ref
        .read(userRepositoryProvider)
        .revokeVerifiedBadge(uid, _adminUid!);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> editUser(String uid, Map<String, dynamic> fields) async {
    if (_adminUid == null) return 'לא מחובר';
    final result =
        await _ref.read(userRepositoryProvider).updateUserAdmin(uid, fields);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> addLocation({
    required String name,
    required String type,
    required String city,
    double? lat,
    double? lng,
  }) async {
    final uid = _adminUid;
    if (uid == null) return 'לא מחובר';
    final result =
        await _ref.read(locationRepositoryProvider).createLocationAdmin(
              name: name,
              type: type,
              city: city,
              lat: lat,
              lng: lng,
              adminUid: uid,
            );
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> updateLocation(
      String id, Map<String, dynamic> fields) async {
    if (_adminUid == null) return 'לא מחובר';
    final result =
        await _ref.read(locationRepositoryProvider).updateLocation(id, fields);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> toggleLocationActive(String id,
      {required bool currentlyActive}) async {
    if (_adminUid == null) return 'לא מחובר';
    final result = await _ref
        .read(locationRepositoryProvider)
        .toggleLocationActive(id, currentlyActive: currentlyActive);
    return result.fold((f) => f.message, (_) => null);
  }
}

final adminControllerProvider =
    Provider<AdminController>((ref) => AdminController(ref));
