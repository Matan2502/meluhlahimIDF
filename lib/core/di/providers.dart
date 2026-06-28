import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/data/datasources/notification_service.dart';
import '../../shared/data/datasources/remote_config_service.dart';
import '../../shared/data/repositories/auth_repository_impl.dart';
import '../../shared/data/repositories/heatmap_repository_impl.dart';
import '../../shared/data/repositories/location_repository_impl.dart';
import '../../shared/data/repositories/report_repository_impl.dart';
import '../../shared/data/repositories/user_repository_impl.dart';
import '../../shared/domain/repositories/auth_repository.dart';
import '../../shared/domain/repositories/heatmap_repository.dart';
import '../../shared/domain/repositories/location_repository.dart';
import '../../shared/domain/repositories/report_repository.dart';
import '../../shared/domain/repositories/user_repository.dart';

// True only when Firebase.initializeApp succeeded. Used to degrade gracefully
// (e.g. on restricted networks that block Google services) instead of crashing.
final firebaseReadyProvider = Provider<bool>((_) => Firebase.apps.isNotEmpty);

// ---- Firebase singletons ----
final firebaseAuthProvider = Provider<FirebaseAuth>((_) => FirebaseAuth.instance);
final firestoreProvider = Provider<FirebaseFirestore>((_) => FirebaseFirestore.instance);
final messagingProvider = Provider<FirebaseMessaging>((_) => FirebaseMessaging.instance);
final remoteConfigProvider =
    Provider<FirebaseRemoteConfig>((_) => FirebaseRemoteConfig.instance);

// ---- Services ----
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(ref.read(messagingProvider)),
);

final remoteConfigServiceProvider = Provider<RemoteConfigService>(
  (ref) => RemoteConfigService(ref.read(remoteConfigProvider)),
);

// ---- Repositories ----
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(
    ref.read(firebaseAuthProvider),
    ref.read(firestoreProvider),
  ),
);

final locationRepositoryProvider = Provider<LocationRepository>(
  (ref) => LocationRepositoryImpl(
    ref.read(firestoreProvider),
    ref.read(notificationServiceProvider),
  ),
);

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepositoryImpl(
    ref.read(firestoreProvider),
    ref.read(remoteConfigServiceProvider),
  ),
);

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepositoryImpl(ref.read(firestoreProvider)),
);

final heatmapRepositoryProvider = Provider<HeatmapRepository>(
  (ref) => HeatmapRepositoryImpl(ref.read(firestoreProvider)),
);

// ---- Admin check ----
final isAdminProvider = FutureProvider.family<bool, String>((ref, uid) async {
  final db = ref.read(firestoreProvider);
  final doc = await db.collection('admins').doc(uid).get();
  return doc.exists;
});
