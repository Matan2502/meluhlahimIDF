import 'package:fpdart/fpdart.dart';
import '../entities/report_entity.dart';
import '../../../core/error/failures.dart';

abstract class ReportRepository {
  Stream<List<ReportEntity>> watchZoneReports(String zoneId);
  Stream<List<ReportEntity>> watchActiveReports(String locationId);
  Stream<ReportEntity?> watchActiveZoneReport(String zoneId);
  Future<Either<Failure, String>> createReport({
    required String locationId,
    required String zoneId,
    required String userId,
    required String username,
    required bool isAnonymous,
    required ReportType type,
    int? mpCount,
    String? description,
    String? photoUrl,
  });
  Future<Either<Failure, Unit>> voteReport({
    required String reportId,
    required String userId,
    required int vote,
  });
  Future<Either<Failure, Unit>> deleteReport(String reportId, String adminUid);
  Future<Either<Failure, List<ReportEntity>>> getRecentReports({
    int limit = 20,
    String? lastDocumentId,
  });
}
