import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;

import 'app.dart';
import 'core/di/providers.dart';
import 'core/utils/extensions.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Hebrew "time ago" messages.
  timeago.setLocaleMessages('he', HeMessages());

  // Boot Firebase. With placeholder firebase_options the connect may fail —
  // we keep going so the UI still renders during local development.
  var firebaseReady = false;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    firebaseReady = true;
  } catch (e) {
    debugPrint('⚠️ Firebase init failed (placeholder config?): $e');
  }

  final container = ProviderContainer();

  // Render immediately; warm up network-bound services in the background so a
  // slow/blocked connection to Google never delays the first frame.
  if (firebaseReady) {
    Future(() async {
      try {
        await container.read(remoteConfigServiceProvider).init();
        await container.read(notificationServiceProvider).init();
      } catch (e) {
        debugPrint('⚠️ Service warmup failed: $e');
      }
    });
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MeluhlahimApp(),
    ),
  );
}
