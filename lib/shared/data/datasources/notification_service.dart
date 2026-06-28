import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Thin wrapper over FCM. Cloud Function `onReportCreate` pushes to the topic
/// `loc_{locationId}`; the client subscribes/unsubscribes to those topics when
/// the user follows/unfollows a location.
class NotificationService {
  final FirebaseMessaging _fcm;
  NotificationService(this._fcm);

  Future<void> init() async {
    try {
      await _fcm.requestPermission(alert: true, badge: true, sound: true);
    } catch (_) {/* web/emulator may not support */}
  }

  Future<void> subscribeToLocation(String locationId) async {
    if (kIsWeb) return; // topic messaging unsupported on web
    try {
      await _fcm.subscribeToTopic('loc_$locationId');
    } catch (_) {}
  }

  Future<void> unsubscribeFromLocation(String locationId) async {
    if (kIsWeb) return;
    try {
      await _fcm.unsubscribeFromTopic('loc_$locationId');
    } catch (_) {}
  }

  Future<String?> getToken() async {
    try {
      return await _fcm.getToken();
    } catch (_) {
      return null;
    }
  }
}
