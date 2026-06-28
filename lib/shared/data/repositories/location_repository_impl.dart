import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fpdart/fpdart.dart';
import '../../domain/entities/location_entity.dart';
import '../../domain/entities/zone_entity.dart';
import '../../domain/repositories/location_repository.dart';
import '../models/location_model.dart';
import '../models/zone_model.dart';
import '../datasources/notification_service.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/app_constants.dart';

class LocationRepositoryImpl implements LocationRepository {
  final FirebaseFirestore _db;
  final NotificationService _notifications;

  LocationRepositoryImpl(this._db, this._notifications);

  CollectionReference get _locations => _db.collection(AppConstants.colLocations);
  CollectionReference get _zones => _db.collection(AppConstants.colZones);
  CollectionReference get _requests => _db.collection(AppConstants.colLocationRequests);
  CollectionReference get _users => _db.collection(AppConstants.colUsers);

  @override
  Stream<List<LocationEntity>> watchAllLocations() {
    return _locations
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => LocationModel.fromFirestore(d)).toList()
          ..sort((a, b) => a.name.compareTo(b.name)));
  }

  @override
  Stream<List<LocationEntity>> watchSubscribedLocations(List<String> ids) {
    if (ids.isEmpty) return Stream.value([]);
    // Firestore whereIn supports up to 30 ids; chunk if needed.
    final chunks = <List<String>>[];
    for (var i = 0; i < ids.length; i += 30) {
      chunks.add(ids.sublist(i, i + 30 > ids.length ? ids.length : i + 30));
    }
    if (chunks.length == 1) {
      return _locations
          .where(FieldPath.documentId, whereIn: chunks.first)
          .snapshots()
          .map((s) => s.docs.map((d) => LocationModel.fromFirestore(d)).toList());
    }
    // Multiple chunks: merge streams.
    return _locations.snapshots().map((s) => s.docs
        .where((d) => ids.contains(d.id))
        .map((d) => LocationModel.fromFirestore(d))
        .toList());
  }

  @override
  Stream<List<ZoneEntity>> watchZones(String locationId) {
    return _zones
        .where('locationId', isEqualTo: locationId)
        .snapshots()
        .map((s) => s.docs.map((d) => ZoneModel.fromFirestore(d)).toList()
          ..sort((a, b) => a.name.compareTo(b.name)));
  }

  @override
  Future<Either<Failure, LocationEntity>> getLocation(String locationId) async {
    try {
      final doc = await _locations.doc(locationId).get();
      if (!doc.exists) return left(const NotFoundFailure('מיקום לא נמצא'));
      return right(LocationModel.fromFirestore(doc));
    } catch (e) {
      return left(ServerFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> subscribeToLocation(String locationId, String userId) async {
    try {
      await _users.doc(userId).update({
        'subscribedLocationIds': FieldValue.arrayUnion([locationId]),
      });
      await _notifications.subscribeToLocation(locationId);
      return right(unit);
    } catch (e) {
      return left(ServerFailure('שגיאה בהרשמה למיקום: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> unsubscribeFromLocation(String locationId, String userId) async {
    try {
      await _users.doc(userId).update({
        'subscribedLocationIds': FieldValue.arrayRemove([locationId]),
      });
      await _notifications.unsubscribeFromLocation(locationId);
      return right(unit);
    } catch (e) {
      return left(ServerFailure('שגיאה בהסרת מיקום: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> requestNewLocation({
    required String requesterId,
    required String name,
    required String type,
    required String city,
    double? lat,
    double? lng,
    String? notes,
  }) async {
    try {
      await _requests.add({
        'requesterId': requesterId,
        'name': name.trim(),
        'type': type,
        'city': city.trim(),
        'lat': lat,
        'lng': lng,
        'notes': notes,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return right(unit);
    } catch (e) {
      return left(ServerFailure('שגיאה בשליחת הבקשה: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> approveLocationRequest(String requestId, String adminUid) async {
    try {
      final reqDoc = await _requests.doc(requestId).get();
      if (!reqDoc.exists) return left(const NotFoundFailure('בקשה לא נמצאה'));
      final data = reqDoc.data() as Map<String, dynamic>;
      await _locations.add({
        'name': data['name'],
        'type': data['type'],
        'city': data['city'],
        'lat': data['lat'],
        'lng': data['lng'],
        'status': 'unknown',
        'zonesCount': 0,
        'subscribersCount': 0,
        'isActive': true,
        'approvedAt': FieldValue.serverTimestamp(),
        'approvedBy': adminUid,
      });
      await _requests.doc(requestId).update({'status': 'approved'});
      return right(unit);
    } catch (e) {
      return left(ServerFailure('שגיאה באישור: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> rejectLocationRequest(String requestId, String adminUid) async {
    try {
      await _requests.doc(requestId).update({'status': 'rejected'});
      return right(unit);
    } catch (e) {
      return left(ServerFailure('שגיאה בדחייה: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> createZone({
    required String locationId,
    required String name,
  }) async {
    try {
      await _zones.add({
        'locationId': locationId,
        'name': name.trim(),
        'status': 'unknown',
        'activeReportId': null,
      });
      await _locations.doc(locationId).update({
        'zonesCount': FieldValue.increment(1),
      });
      return right(unit);
    } catch (e) {
      return left(ServerFailure('שגיאה ביצירת אזור: $e'));
    }
  }

  @override
  Stream<List<LocationEntity>> watchAllLocationsAdmin() {
    return _locations
        .orderBy('name')
        .snapshots()
        .map((s) => s.docs.map((d) => LocationModel.fromFirestore(d)).toList());
  }

  @override
  Future<Either<Failure, Unit>> createLocationAdmin({
    required String name,
    required String type,
    required String city,
    double? lat,
    double? lng,
    required String adminUid,
  }) async {
    try {
      await _locations.add({
        'name': name.trim(),
        'type': type,
        'city': city.trim(),
        'lat': lat,
        'lng': lng,
        'status': 'unknown',
        'zonesCount': 0,
        'subscribersCount': 0,
        'isActive': true,
        'approvedAt': FieldValue.serverTimestamp(),
        'approvedBy': adminUid,
      });
      return right(unit);
    } catch (e) {
      return left(ServerFailure('שגיאה בהוספת מקום: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateLocation(
      String id, Map<String, dynamic> fields) async {
    try {
      await _locations.doc(id).update(fields);
      return right(unit);
    } catch (e) {
      return left(ServerFailure('שגיאה בעדכון מקום: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> toggleLocationActive(
      String id, {required bool currentlyActive}) async {
    try {
      await _locations.doc(id).update({'isActive': !currentlyActive});
      return right(unit);
    } catch (e) {
      return left(ServerFailure('שגיאה בשינוי סטטוס מקום: $e'));
    }
  }
}
