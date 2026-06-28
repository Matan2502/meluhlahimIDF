import 'package:equatable/equatable.dart';
import 'location_entity.dart';

class ZoneEntity extends Equatable {
  final String id;
  final String locationId;
  final String name;
  final LocationStatus status;
  final String? activeReportId;

  const ZoneEntity({
    required this.id,
    required this.locationId,
    required this.name,
    required this.status,
    this.activeReportId,
  });

  bool get hasActiveReport => activeReportId != null;

  @override
  List<Object?> get props => [id, locationId, name, status, activeReportId];
}
