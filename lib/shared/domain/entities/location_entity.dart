import 'package:equatable/equatable.dart';

enum LocationType { base, trainStation, busStation, other }

enum LocationStatus { clean, active, unknown }

class LocationEntity extends Equatable {
  final String id;
  final String name;
  final LocationType type;
  final String city;
  final double? lat;
  final double? lng;
  final LocationStatus status;
  final int zonesCount;
  final int subscribersCount;
  final bool isActive;
  final DateTime? approvedAt;
  final String? approvedBy;

  const LocationEntity({
    required this.id,
    required this.name,
    required this.type,
    required this.city,
    this.lat,
    this.lng,
    required this.status,
    required this.zonesCount,
    required this.subscribersCount,
    required this.isActive,
    this.approvedAt,
    this.approvedBy,
  });

  String get typeLabel {
    switch (type) {
      case LocationType.base:
        return 'בסיס';
      case LocationType.trainStation:
        return 'תחנת רכבת';
      case LocationType.busStation:
        return 'תחנה מרכזית';
      case LocationType.other:
        return 'אחר';
    }
  }

  bool get hasCoordinates => lat != null && lng != null;

  @override
  List<Object?> get props => [id, name, type, city, status, zonesCount, subscribersCount, isActive];
}
