import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../auth/domain/session.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    ref.listen<AsyncValue<Session?>>(
      authControllerProvider,
      (previous, next) {
        next.whenOrNull(
          data: (session) {
            final target = session == null ? AppRoutes.login : AppRoutes.home;
            if (context.mounted) {
              context.go(target);
            }
          },
          error: (_, __) {
            if (context.mounted) {
              context.go(AppRoutes.login);
            }
          },
        );
      },
    );

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0BA360), Color(0xFF3CBA92)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.energy_savings_leaf, size: 72, color: theme.colorScheme.onPrimary),
              const SizedBox(height: 16),
              Text(
                'UIS Go',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const CircularProgressIndicator(color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
