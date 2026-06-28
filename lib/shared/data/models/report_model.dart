import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/report_entity.dart';

class ReportModel extends ReportEntity {
  const ReportModel({
    required super.id,
    required super.locationId,
    required super.zoneId,
    required super.userId,
    required super.username,
    required super.isAnonymous,
    required super.type,
    super.mpCount,
    super.description,
    super.photoUrl,
    required super.upvotes,
    required super.downvotes,
    required super.confidence,
    required super.status,
    super.expiresAt,
    required super.createdAt,
    super.userVote,
  });

  factory ReportModel.fromFirestore(DocumentSnapshot doc, {int? userVote}) {
    final data = doc.data() as Map<String, dynamic>;
    return ReportModel(
      id: doc.id,
      locationId: data['locationId'] ?? '',
      zoneId: data['zoneId'] ?? '',
      userId: data['userId'] ?? '',
      username: data['username'] ?? 'חייל אנונימי',
      isAnonymous: data['isAnonymous'] ?? false,
      type: _typeFromString(data['type']),
      mpCount: data['mpCount'],
      description: data['description'],
      photoUrl: data['photoUrl'],
      upvotes: data['upvotes'] ?? 0,
      downvotes: data['downvotes'] ?? 0,
      confidence: data['confidence'] ?? 0,
      status: _statusFromString(data['status']),
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      userVote: userVote,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'locationId': locationId,
    'zoneId': zoneId,
    'userId': userId,
    'username': isAnonymous ? 'חייל אנונימי' : username,
    'isAnonymous': isAnonymous,
    'type': type.name,
    'mpCount': mpCount,
    'description': description,
    'photoUrl': photoUrl,
    'upvotes': upvotes,
    'downvotes': downvotes,
    'confidence': confidence,
    'status': status.name,
    'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
    'createdAt': FieldValue.serverTimestamp(),
  };

  static ReportType _typeFromString(String? s) {
    return ReportType.values.firstWhere((e) => e.name == s, orElse: () => ReportType.mp);
  }

  static ReportStatus _statusFromString(String? s) {
    return ReportStatus.values.firstWhere((e) => e.name == s, orElse: () => ReportStatus.active);
  }
}
