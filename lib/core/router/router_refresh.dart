import 'dart:async';
import 'package:flutter/foundation.dart';

/// Bridges a [Stream] to [Listenable] so GoRouter re-evaluates redirects when
/// auth state changes.
class GoRouterRefreshStream extends ChangeNotifier {
  late final StreamSubscription<dynamic> _sub;

  /// True once the underlying stream has produced its first event. Lets the
  /// router avoid redirecting before the auth state is actually known.
  bool ready = false;

  GoRouterRefreshStream(Stream<dynamic> stream) {
    _sub = stream.asBroadcastStream().listen((_) {
      ready = true;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
