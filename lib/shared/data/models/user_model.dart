import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/user_entity.dart';
import '../../../core/utils/app_constants.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.uid,
    required super.username,
    required super.email,
    required super.points,
    required super.displayRank,
    required super.totalReports,
    required super.anonymousReports,
    required super.accuracy,
    required super.isVerifiedReporter,
    super.verifiedAt,
    required super.subscribedLocationIds,
    required super.streakDays,
    super.lastActiveAt,
    required super.createdAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      username: data['username'] ?? '',
      email: data['email'] ?? '',
      points: data['points'] ?? 0,
      displayRank: data['displayRank'] ?? AppConstants.rankForPoints(0),
      totalReports: data['totalReports'] ?? 0,
      anonymousReports: data['anonymousReports'] ?? 0,
      accuracy: (data['accuracy'] ?? 0.0).toDouble(),
      isVerifiedReporter: data['isVerifiedReporter'] ?? false,
      verifiedAt: (data['verifiedAt'] as Timestamp?)?.toDate(),
      subscribedLocationIds: List<String>.from(data['subscribedLocationIds'] ?? []),
      streakDays: data['streakDays'] ?? 0,
      lastActiveAt: (data['lastActiveAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'username': username,
    'email': email,
    'points': points,
    'displayRank': displayRank,
    'totalReports': totalReports,
    'anonymousReports': anonymousReports,
    'accuracy': accuracy,
    'isVerifiedReporter': isVerifiedReporter,
    'verifiedAt': verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
    'subscribedLocationIds': subscribedLocationIds,
    'streakDays': streakDays,
    'lastActiveAt': lastActiveAt != null ? Timestamp.fromDate(lastActiveAt!) : null,
    'createdAt': Timestamp.fromDate(createdAt),
  };

  factory UserModel.newUser({
    required String uid,
    required String username,
    required String email,
  }) {
    return UserModel(
      uid: uid,
      username: username,
      email: email,
      points: 0,
      displayRank: AppConstants.ranks.first.name,
      totalReports: 0,
      anonymousReports: 0,
      accuracy: 0,
      isVerifiedReporter: false,
      subscribedLocationIds: [],
      streakDays: 0,
      createdAt: DateTime.now(),
    );
  }
}
