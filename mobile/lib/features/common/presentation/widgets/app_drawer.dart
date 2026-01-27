import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../actions/domain/default_quick_actions.dart';
import '../../../actions/presentation/controllers/quick_actions_controller.dart';
import '../../../actions/presentation/utils/quick_action_icon.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../profile/presentation/controllers/profile_controller.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileControllerProvider).valueOrNull;
    final quickActionsAsync = ref.watch(quickActionsControllerProvider);

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            ListTile(
              leading: CircleAvatar(
                child: Text(
                  _initials(profile?.fullName ?? profile?.email ?? 'U'),
                ),
              ),
              title: Text(profile?.fullName ?? 'UIS Go'),
              subtitle: Text(profile?.email ?? 'Conéctate'),
            ),
                  ListTile(
                    leading: const Icon(Icons.group),
                    title: const Text('Mis grupos'),
                    onTap: () {
                      Navigator.of(context).pop();
                      context.go(AppRoutes.groups);
                    },
                  ),
            const Divider(),
            Expanded(
              child: quickActionsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => ListView(
                  children: [
                    _DrawerEntryTile(
                      label: 'Inicio',
                      icon: Icons.chat_bubble_rounded,
                      route: AppRoutes.home,
                      onTap: () => _navigate(context, AppRoutes.home),
                    ),
                    ListTile(
                      title: Text('Error cargando accesos: $error'),
                      leading: const Icon(Icons.warning),
                    ),
                  ],
                ),
                data: (actions) {
                  final items = actions.isNotEmpty ? actions : defaultQuickActions;
                  return ListView(
                    children: [
                      for (final action in items)
                        _DrawerEntryTile(
                          label: action.title,
                          icon: quickActionIcon(action.icon),
                          route: action.targetRoute,
                          onTap: () => _navigate(context, action.targetRoute),
                        ),
                    ],
                  );
                },
              ),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Cerrar sesión'),
              onTap: () async {
                await ref.read(authControllerProvider.notifier).logout();
                if (context.mounted) {
                  context.go(AppRoutes.login);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _navigate(BuildContext context, String route) {
    Navigator.of(context).pop();
    context.go(route);
  }

  String _initials(String value) {
    final trimmed = value.trim();
    if (trimmed.length <= 2) return trimmed.toUpperCase();
    final parts = trimmed.split(' ');
    if (parts.length == 1) {
      return trimmed.substring(0, 2).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

class _DrawerEntryTile extends StatelessWidget {
  const _DrawerEntryTile({
    required this.label,
    required this.icon,
    required this.route,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final String route;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      onTap: onTap,
    );
  }
}
