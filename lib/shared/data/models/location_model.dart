import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/location_entity.dart';

class LocationModel extends LocationEntity {
  const LocationModel({
    required super.id,
    required super.name,
    required super.type,
    required super.city,
    super.lat,
    super.lng,
    required super.status,
    required super.zonesCount,
    required super.subscribersCount,
    required super.isActive,
    super.approvedAt,
    super.approvedBy,
  });

  factory LocationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LocationModel(
      id: doc.id,
      name: data['name'] ?? '',
      type: _typeFromString(data['type']),
      city: data['city'] ?? '',
      lat: (data['lat'] as num?)?.toDouble(),
      lng: (data['lng'] as num?)?.toDouble(),
      status: _statusFromString(data['status']),
      zonesCount: data['zonesCount'] ?? 0,
      subscribersCount: data['subscribersCount'] ?? 0,
      isActive: data['isActive'] ?? true,
      approvedAt: (data['approvedAt'] as Timestamp?)?.toDate(),
      approvedBy: data['approvedBy'],
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'type': type.name,
    'city': city,
    'lat': lat,
    'lng': lng,
    'status': status.name,
    'zonesCount': zonesCount,
    'subscribersCount': subscribersCount,
    'isActive': isActive,
    'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
    'approvedBy': approvedBy,
  };

  static LocationType _typeFromString(String? s) {
    return LocationType.values.firstWhere((e) => e.name == s, orElse: () => LocationType.other);
  }

  static LocationStatus _statusFromString(String? s) {
    return LocationStatus.values.firstWhere((e) => e.name == s, orElse: () => LocationStatus.unknown);
  }
}
