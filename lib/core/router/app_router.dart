import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/map/presentation/screens/map_screen.dart';
import '../../features/locations/presentation/screens/locations_browse_screen.dart';
import '../../features/locations/presentation/screens/location_detail_screen.dart';
import '../../features/locations/presentation/screens/request_location_screen.dart';
import '../../features/reports/presentation/screens/create_report_screen.dart';
import '../../features/heatmap/presentation/screens/heatmap_screen.dart';
import '../../features/leaderboard/presentation/screens/leaderboard_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/subscriptions_screen.dart';
import '../../features/admin/presentation/screens/admin_screen.dart';
import '../di/providers.dart';
import 'router_refresh.dart';
import 'app_shell.dart';

class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const map = '/map';
  static const leaderboard = '/leaderboard';
  static const profile = '/profile';
  static const browse = '/browse';
  static const requestLocation = '/request-location';
  static const report = '/report';
  static const subscriptions = '/subscriptions';
  static const admin = '/admin';
  static String locationDetail(String id) => '/location/$id';
  static String heatmap(String id) => '/heatmap/$id';
}

final _rootKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  // Gate on the RAW Firebase auth state: `currentUser` is updated synchronously
  // before `authStateChanges()` fires, so the redirect never reads a stale value
  // (unlike the Firestore-augmented authStateProvider, which lagged the refresh
  // and left freshly-signed-in users stuck on the login screen).
  final auth = ref.read(firebaseAuthProvider);
  final refresh = GoRouterRefreshStream(auth.authStateChanges());
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    // Start on login so a cold start (or a still-resolving / misconfigured auth
    // backend) shows the sign-in UI rather than a blank home spinner. Once auth
    // resolves to a signed-in user the redirect below sends them to home.
    initialLocation: AppRoutes.login,
    refreshListenable: refresh,
    redirect: (context, state) {
      // Don't decide until Firebase has reported the (restored) auth state once.
      if (!refresh.ready) return null;

      final loggedIn = auth.currentUser != null;
      final loc = state.matchedLocation;
      final onAuthPage = loc == AppRoutes.login || loc == AppRoutes.register;

      if (!loggedIn && !onAuthPage) return AppRoutes.login;
      if (loggedIn && onAuthPage) return AppRoutes.home;
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: AppRoutes.register, builder: (_, _) => const RegisterScreen()),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navShell) => AppShell(navigationShell: navShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.home, builder: (_, _) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.map, builder: (_, _) => const MapScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.leaderboard, builder: (_, _) => const LeaderboardScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.profile, builder: (_, _) => const ProfileScreen()),
          ]),
        ],
      ),

      GoRoute(
        path: AppRoutes.browse,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const LocationsBrowseScreen(),
      ),
      GoRoute(
        path: '/location/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => LocationDetailScreen(locationId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.requestLocation,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const RequestLocationScreen(),
      ),
      GoRoute(
        path: AppRoutes.report,
        parentNavigatorKey: _rootKey,
        builder: (_, state) {
          final extra = state.extra as CreateReportArgs?;
          return CreateReportScreen(args: extra);
        },
      ),
      GoRoute(
        path: '/heatmap/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => HeatmapScreen(locationId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.subscriptions,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const SubscriptionsScreen(),
      ),
      GoRoute(
        path: AppRoutes.admin,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const AdminScreen(),
      ),
    ],
  );
});
