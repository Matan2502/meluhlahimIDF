import 'package:fpdart/fpdart.dart';
import '../entities/location_entity.dart';
import '../entities/zone_entity.dart';
import '../../../core/error/failures.dart';

abstract class LocationRepository {
  Stream<List<LocationEntity>> watchAllLocations();
  Stream<List<LocationEntity>> watchSubscribedLocations(List<String> ids);
  Stream<List<ZoneEntity>> watchZones(String locationId);
  Future<Either<Failure, LocationEntity>> getLocation(String locationId);
  Future<Either<Failure, Unit>> subscribeToLocation(String locationId, String userId);
  Future<Either<Failure, Unit>> unsubscribeFromLocation(String locationId, String userId);
  Future<Either<Failure, Unit>> requestNewLocation({
    required String requesterId,
    required String name,
    required String type,
    required String city,
    double? lat,
    double? lng,
    String? notes,
  });
  Future<Either<Failure, Unit>> approveLocationRequest(String requestId, String adminUid);
  Future<Either<Failure, Unit>> rejectLocationRequest(String requestId, String adminUid);
  Future<Either<Failure, Unit>> createZone({
    required String locationId,
    required String name,
  });
  Stream<List<LocationEntity>> watchAllLocationsAdmin();
  Future<Either<Failure, Unit>> createLocationAdmin({
    required String name,
    required String type,
    required String city,
    double? lat,
    double? lng,
    required String adminUid,
  });
  Future<Either<Failure, Unit>> updateLocation(String id, Map<String, dynamic> fields);
  Future<Either<Failure, Unit>> toggleLocationActive(String id, {required bool currentlyActive});
}
