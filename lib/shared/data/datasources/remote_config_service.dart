import 'package:firebase_remote_config/firebase_remote_config.dart';
import '../../../core/utils/app_constants.dart';

/// Wraps Firebase Remote Config with safe defaults so that tunable values
/// (report expiry, vote bonuses, verified thresholds…) can change without an
/// app release. Falls back to constants if the fetch fails or before init.
class RemoteConfigService {
  final FirebaseRemoteConfig _rc;
  RemoteConfigService(this._rc);

  static Map<String, dynamic> get _defaults => {
    AppConstants.rcMaxReportAgeMin: AppConstants.defaultReportAgeMin,
    AppConstants.rcUpvoteBonus: AppConstants.defaultUpvoteBonus,
    AppConstants.rcDownvotePenalty: AppConstants.defaultDownvotePenalty,
    AppConstants.rcCleanThreshold: AppConstants.defaultCleanThreshold,
    AppConstants.rcVerifiedMinReports: AppConstants.defaultVerifiedMinReports,
    AppConstants.rcVerifiedMinAccuracy: AppConstants.defaultVerifiedMinAccuracy,
    AppConstants.rcSosCooldownHours: AppConstants.defaultSosCooldownHours,
  };

  Future<void> init() async {
    try {
      await _rc.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(hours: 1),
      ));
      await _rc.setDefaults(_defaults);
      await _rc.fetchAndActivate();
    } catch (_) {
      // Defaults remain in effect — non-fatal.
    }
  }

  int get maxReportAgeMinutes => _rc.getInt(AppConstants.rcMaxReportAgeMin);
  int get upvoteBonusMinutes => _rc.getInt(AppConstants.rcUpvoteBonus);
  int get downvotePenaltyMinutes => _rc.getInt(AppConstants.rcDownvotePenalty);
  int get cleanThreshold => _rc.getInt(AppConstants.rcCleanThreshold);
}
