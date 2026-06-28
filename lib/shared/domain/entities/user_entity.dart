import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String uid;
  final String username;
  final String email;
  final int points;
  final String displayRank;
  final int totalReports;
  final int anonymousReports;
  final double accuracy;
  final bool isVerifiedReporter;
  final DateTime? verifiedAt;
  final List<String> subscribedLocationIds;
  final int streakDays;
  final DateTime? lastActiveAt;
  final DateTime createdAt;

  const UserEntity({
    required this.uid,
    required this.username,
    required this.email,
    required this.points,
    required this.displayRank,
    required this.totalReports,
    required this.anonymousReports,
    required this.accuracy,
    required this.isVerifiedReporter,
    this.verifiedAt,
    required this.subscribedLocationIds,
    required this.streakDays,
    this.lastActiveAt,
    required this.createdAt,
  });

  UserEntity copyWith({
    int? points,
    String? displayRank,
    int? totalReports,
    double? accuracy,
    bool? isVerifiedReporter,
    List<String>? subscribedLocationIds,
    int? streakDays,
    DateTime? lastActiveAt,
  }) {
    return UserEntity(
      uid: uid,
      username: username,
      email: email,
      points: points ?? this.points,
      displayRank: displayRank ?? this.displayRank,
      totalReports: totalReports ?? this.totalReports,
      anonymousReports: anonymousReports,
      accuracy: accuracy ?? this.accuracy,
      isVerifiedReporter: isVerifiedReporter ?? this.isVerifiedReporter,
      verifiedAt: verifiedAt,
      subscribedLocationIds: subscribedLocationIds ?? this.subscribedLocationIds,
      streakDays: streakDays ?? this.streakDays,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [uid, username, points, displayRank, totalReports, accuracy, isVerifiedReporter, subscribedLocationIds, streakDays];
}
