import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/zone_entity.dart';
import '../../domain/entities/location_entity.dart';

class ZoneModel extends ZoneEntity {
  const ZoneModel({
    required super.id,
    required super.locationId,
    required super.name,
    required super.status,
    super.activeReportId,
  });

  factory ZoneModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ZoneModel(
      id: doc.id,
      locationId: data['locationId'] ?? '',
      name: data['name'] ?? '',
      status: _statusFromString(data['status']),
      activeReportId: data['activeReportId'],
    );
  }

  Map<String, dynamic> toFirestore() => {
    'locationId': locationId,
    'name': name,
    'status': status.name,
    'activeReportId': activeReportId,
  };

  static LocationStatus _statusFromString(String? s) {
    return LocationStatus.values.firstWhere((e) => e.name == s, orElse: () => LocationStatus.unknown);
  }
}
