import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../shared/domain/entities/report_entity.dart';

/// Live report list for a zone.
final zoneReportsProvider = StreamProvider.family<List<ReportEntity>, String>((ref, zoneId) {
  return ref.watch(reportRepositoryProvider).watchZoneReports(zoneId);
});

/// The single currently-active report in a zone (drives the warning banner).
final activeZoneReportProvider = StreamProvider.family<ReportEntity?, String>((ref, zoneId) {
  return ref.watch(reportRepositoryProvider).watchActiveZoneReport(zoneId);
});

/// All active reports for a location (location detail header / map popups).
final activeLocationReportsProvider =
    StreamProvider.family<List<ReportEntity>, String>((ref, locationId) {
  return ref.watch(reportRepositoryProvider).watchActiveReports(locationId);
});

class CreateReportData {
  final String locationId;
  final String zoneId;
  final ReportType type;
  final int? mpCount;
  final String? description;
  final bool isAnonymous;
  final String? photoUrl;

  const CreateReportData({
    required this.locationId,
    required this.zoneId,
    required this.type,
    this.mpCount,
    this.description,
    this.isAnonymous = false,
    this.photoUrl,
  });
}

/// Create + vote action controller.
class ReportController {
  final Ref _ref;
  ReportController(this._ref);

  /// Returns null on success, or an error message.
  Future<String?> create(CreateReportData data) async {
    final user = _ref.read(currentUserProvider).valueOrNull;
    if (user == null) return 'יש להתחבר תחילה';
    final result = await _ref.read(reportRepositoryProvider).createReport(
          locationId: data.locationId,
          zoneId: data.zoneId,
          userId: user.uid,
          username: user.username,
          isAnonymous: data.isAnonymous,
          type: data.type,
          mpCount: data.mpCount,
          description: data.description,
          photoUrl: data.photoUrl,
        );
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> vote(String reportId, int vote) async {
    final user = _ref.read(currentUserProvider).valueOrNull;
    if (user == null) return 'יש להתחבר תחילה';
    final result = await _ref.read(reportRepositoryProvider).voteReport(
          reportId: reportId,
          userId: user.uid,
          vote: vote,
        );
    return result.fold((f) => f.message, (_) => null);
  }
}

final reportControllerProvider = Provider<ReportController>((ref) => ReportController(ref));
