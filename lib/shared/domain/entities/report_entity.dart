import 'package:equatable/equatable.dart';

enum ReportType { mp, rsr, clean }

enum ReportStatus { active, expired, clean }

class ReportEntity extends Equatable {
  final String id;
  final String locationId;
  final String zoneId;
  final String userId;
  final String username;
  final bool isAnonymous;
  final ReportType type;
  final int? mpCount;
  final String? description;
  final String? photoUrl;
  final int upvotes;
  final int downvotes;
  final int confidence;
  final ReportStatus status;
  final DateTime? expiresAt;
  final DateTime createdAt;
  final int? userVote;

  const ReportEntity({
    required this.id,
    required this.locationId,
    required this.zoneId,
    required this.userId,
    required this.username,
    required this.isAnonymous,
    required this.type,
    this.mpCount,
    this.description,
    this.photoUrl,
    required this.upvotes,
    required this.downvotes,
    required this.confidence,
    required this.status,
    this.expiresAt,
    required this.createdAt,
    this.userVote,
  });

  String get typeLabel {
    switch (type) {
      case ReportType.mp:
        return 'מ"צ';
      case ReportType.rsr:
        return 'רס"ר';
      case ReportType.clean:
        return 'נקי';
    }
  }

  bool get isActive => status == ReportStatus.active;

  Duration? get timeRemaining {
    if (expiresAt == null) return null;
    final remaining = expiresAt!.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  @override
  List<Object?> get props => [id, locationId, zoneId, userId, type, upvotes, downvotes, status, expiresAt, createdAt, userVote];
}
