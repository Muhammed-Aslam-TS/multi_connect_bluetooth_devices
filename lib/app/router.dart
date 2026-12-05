import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/audio/screens/audio_control_screen.dart';
import '../features/bluetooth/screens/discovery_screen.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/groups/screens/groups_screen.dart';
import '../features/onboarding/screens/onboarding_screen.dart';
import '../features/onboarding/screens/splash_screen.dart';
import '../features/settings/screens/settings_screen.dart';
import '../features/speakers/screens/my_speakers_screen.dart';
import '../features/speakers/screens/speaker_detail_screen.dart';
import '../shared/widgets/sonic_scaffold.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Declarative GoRouter configuration for SonicSync.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SettingsScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return SonicScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/discover',
                builder: (context, state) => const DiscoveryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/speakers',
                builder: (context, state) => const MySpeakersScreen(),
                routes: [
                  GoRoute(
                    path: ':speakerId',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) {
                      final speakerId = state.pathParameters['speakerId'] ?? '';
                      return SpeakerDetailScreen(speakerId: speakerId);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/groups',
                builder: (context, state) => const GroupsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/audio',
                builder: (context, state) => const AudioControlScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
