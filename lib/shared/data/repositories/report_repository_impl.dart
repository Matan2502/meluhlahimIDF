import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fpdart/fpdart.dart';
import '../../domain/entities/report_entity.dart';
import '../../domain/repositories/report_repository.dart';
import '../models/report_model.dart';
import '../datasources/remote_config_service.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/app_constants.dart';

class ReportRepositoryImpl implements ReportRepository {
  final FirebaseFirestore _db;
  final RemoteConfigService _remoteConfig;

  ReportRepositoryImpl(this._db, this._remoteConfig);

  CollectionReference get _reports => _db.collection(AppConstants.colReports);
  CollectionReference get _zones => _db.collection(AppConstants.colZones);

  @override
  Stream<List<ReportEntity>> watchZoneReports(String zoneId) {
    return _reports
        .where('zoneId', isEqualTo: zoneId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((s) => s.docs.map((d) => ReportModel.fromFirestore(d)).toList());
  }

  @override
  Stream<List<ReportEntity>> watchActiveReports(String locationId) {
    return _reports
        .where('locationId', isEqualTo: locationId)
        .where('status', isEqualTo: ReportStatus.active.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => ReportModel.fromFirestore(d)).toList());
  }

  @override
  Stream<ReportEntity?> watchActiveZoneReport(String zoneId) {
    return _reports
        .where('zoneId', isEqualTo: zoneId)
        .where('status', isEqualTo: ReportStatus.active.name)
        .limit(1)
        .snapshots()
        .map((s) => s.docs.isEmpty ? null : ReportModel.fromFirestore(s.docs.first));
  }

  @override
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
  }) async {
    try {
      final expiresAt = DateTime.now().add(
        Duration(minutes: _remoteConfig.maxReportAgeMinutes),
      );
      final docRef = _reports.doc();
      await docRef.set({
        'locationId': locationId,
        'zoneId': zoneId,
        'userId': userId,
        'username': isAnonymous ? 'חייל אנונימי' : username,
        'isAnonymous': isAnonymous,
        'type': type.name,
        'mpCount': mpCount,
        'description': description,
        'photoUrl': photoUrl,
        'upvotes': 0,
        'downvotes': 0,
        'confidence': 50,
        'status': ReportStatus.active.name,
        'expiresAt': type == ReportType.clean ? null : Timestamp.fromDate(expiresAt),
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Optimistically reflect status on the ZONE only, for instant UI.
      // The LOCATION status is derived server-side from ALL its zones
      // (onReportCreate -> recomputeLocationStatus), so a single report can
      // never blindly mark the whole base clean/active. Do NOT write
      // _locations.status here.
      final newStatus = type == ReportType.clean
          ? LocationStatusValue.clean
          : LocationStatusValue.active;
      await _zones.doc(zoneId).update({
        'status': newStatus,
        'activeReportId': type == ReportType.clean ? null : docRef.id,
      });

      return right(docRef.id);
    } catch (e) {
      return left(ServerFailure('שגיאה בשליחת דיווח: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> voteReport({
    required String reportId,
    required String userId,
    required int vote,
  }) async {
    try {
      final voteRef = _reports
          .doc(reportId)
          .collection(AppConstants.colUserVotes)
          .doc(userId);

      final existing = await voteRef.get();
      if (existing.exists) {
        return left(const ValidationFailure('כבר הצבעת על דיווח זה'));
      }

      // Write the vote; the onVoteCreate Cloud Function adjusts counters,
      // expiresAt and reporter points atomically server-side.
      await voteRef.set({
        'vote': vote,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return right(unit);
    } catch (e) {
      return left(ServerFailure('שגיאה בהצבעה: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteReport(String reportId, String adminUid) async {
    try {
      await _reports.doc(reportId).update({'status': ReportStatus.expired.name});
      return right(unit);
    } catch (e) {
      return left(ServerFailure('שגיאה במחיקת דיווח: $e'));
    }
  }

  @override
  Future<Either<Failure, List<ReportEntity>>> getRecentReports({
    int limit = 20,
    String? lastDocumentId,
  }) async {
    try {
      Query q = _reports.orderBy('createdAt', descending: true).limit(limit);
      if (lastDocumentId != null) {
        final lastDoc = await _reports.doc(lastDocumentId).get();
        if (lastDoc.exists) q = q.startAfterDocument(lastDoc);
      }
      final snap = await q.get();
      return right(snap.docs.map((d) => ReportModel.fromFirestore(d)).toList());
    } catch (e) {
      return left(ServerFailure('$e'));
    }
  }
}

/// String values matching LocationStatus.name for cross-collection writes.
class LocationStatusValue {
  static const clean = 'clean';
  static const active = 'active';
  static const unknown = 'unknown';
}
