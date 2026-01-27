import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/activities/presentation/screens/activities_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/coins/presentation/screens/coins_screen.dart';
import '../../features/common/presentation/screens/splash_screen.dart';
import '../../features/groups/presentation/screens/groups_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/map/presentation/screens/map_screen.dart';
import '../../features/news/presentation/screens/news_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/questions/presentation/screens/questions_screen.dart';
import '../../features/wellness/presentation/screens/wellness_screen.dart';
import 'routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.coins,
        builder: (context, state) => const CoinsScreen(),
      ),
      GoRoute(
        path: AppRoutes.activities,
        builder: (context, state) => const ActivitiesScreen(),
      ),
      GoRoute(
        path: AppRoutes.questions,
        builder: (context, state) => const QuestionsScreen(),
      ),
      GoRoute(
        path: AppRoutes.wellness,
        builder: (context, state) => const WellnessScreen(),
      ),
      GoRoute(
        path: AppRoutes.map,
        builder: (context, state) => const MapScreen(),
      ),
      GoRoute(
        path: AppRoutes.news,
        builder: (context, state) => const NewsScreen(),
      ),
      GoRoute(
        path: AppRoutes.groups,
        builder: (context, state) => const GroupsScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Ruta no encontrada: ${state.uri.toString()}'),
      ),
    ),
  );
});
