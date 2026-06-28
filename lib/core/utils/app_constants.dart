class AppConstants {
  static const appName = 'meluhlahimIDF';
  static const appVersion = '1.0.0';

  // Firestore collections
  static const colUsers = 'users';
  static const colAdmins = 'admins';
  static const colLocations = 'locations';
  static const colZones = 'zones';
  static const colReports = 'reports';
  static const colVotes = 'votes';
  static const colUserVotes = 'userVotes';
  static const colLocationRequests = 'locationRequests';
  static const colHeatmap = 'heatmapData';
  static const colHourly = 'hourly';
  static const colUserFollows = 'userFollows';
  static const colFollowing = 'following';

  // Remote config keys (defaults used if fetch fails)
  static const rcMaxReportAgeMin = 'max_report_age_minutes';
  static const rcUpvoteBonus = 'upvote_bonus_minutes';
  static const rcDownvotePenalty = 'downvote_penalty_minutes';
  static const rcCleanThreshold = 'clean_report_threshold';
  static const rcVerifiedMinReports = 'verified_min_reports';
  static const rcVerifiedMinAccuracy = 'verified_min_accuracy';
  static const rcSosCooldownHours = 'sos_cooldown_hours';

  // Default remote config values
  static const defaultReportAgeMin = 60;
  static const defaultUpvoteBonus = 15;
  static const defaultDownvotePenalty = 20;
  static const defaultCleanThreshold = 5;
  static const defaultVerifiedMinReports = 50;
  static const defaultVerifiedMinAccuracy = 0.8;
  static const defaultSosCooldownHours = 4;

  // Points
  static const pointsFirstReport = 10;
  static const pointsRepeatReport = 5;
  static const pointsAnonymousMultiplier = 0.5;
  static const pointsCleanReport = 8;
  static const pointsConfirmBonus = 5;
  static const pointsUpvote = 2;
  static const pointsDailyLogin = 1;
  static const pointsStreakBonus = 20;

  // Ranks
  static const ranks = [
    (name: 'טירון', minPoints: 0),
    (name: 'לוחם', minPoints: 51),
    (name: 'מקצוען', minPoints: 201),
    (name: 'אגדה', minPoints: 501),
  ];

  static String rankForPoints(int points) {
    String rank = ranks.first.name;
    for (final r in ranks) {
      if (points >= r.minPoints) rank = r.name;
    }
    return rank;
  }
}
