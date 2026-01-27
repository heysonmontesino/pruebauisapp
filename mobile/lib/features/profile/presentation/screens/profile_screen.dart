import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/routes.dart';
import '../../../actions/domain/default_quick_actions.dart';
import '../../../actions/presentation/controllers/quick_actions_controller.dart';
import '../../../actions/presentation/utils/quick_action_icon.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../common/presentation/widgets/app_back_button.dart';
import '../../domain/profile.dart';
import '../controllers/profile_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileControllerProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Mi Perfil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed:
                () => ref.read(profileControllerProvider.notifier).refresh(),
          ),
        ],
      ),
      body: profileAsync.when(
        data:
            (profile) => RefreshIndicator(
              onRefresh:
                  () => ref.read(profileControllerProvider.notifier).refresh(),
              child: _ProfileView(profile: profile),
            ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ProfileError(error: error.toString()),
      ),
    );
  }
}

class _ProfileView extends ConsumerWidget {
  const _ProfileView({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat.yMMMM('es');
    final quickActionsAsync = ref.watch(quickActionsControllerProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: Column(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 52,
                    backgroundColor: theme.colorScheme.primary.withValues(
                      alpha: 0.15,
                    ),
                    child: Text(
                      _initials(profile.fullName ?? profile.email),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 4,
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: theme.colorScheme.primary,
                      child: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                profile.fullName ?? profile.email,
                style: theme.textTheme.titleMedium,
              ),
              Text(profile.email, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _StatsRow(
          stats: [
            _ProfileStat(
              label: 'Coins',
              value: profile.coinsBalance.toString(),
            ),
            _ProfileStat(label: 'Nivel', value: profile.level.toString()),
            _ProfileStat(
              label: 'Preguntas',
              value: profile.questionsAnswered.toString(),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _ProgressSection(
          percentage: profile.xpProgress.clamp(0, 1),
          remainingXp: profile.xpToNext,
          level: profile.level,
        ),
        const SizedBox(height: 24),
        _InfoCard(
          title: 'Información de cuenta',
          items: [
            ('Email', profile.email),
            ('Miembro desde', dateFormat.format(profile.createdAt)),
            ('Rol', profile.role),
          ],
        ),
        const SizedBox(height: 24),
        SwitchListTile.adaptive(
          value: true,
          onChanged: (_) {},
          title: const Text('Notificaciones'),
          subtitle: const Text('Recibe alertas importantes y recordatorios'),
        ),
        const SizedBox(height: 8),
        Text('Acciones rápidas', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        quickActionsAsync.when(
          loading:
              () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              ),
          error:
              (error, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No pudimos cargar las acciones: $error',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
          data: (actions) {
            final items = actions.isNotEmpty ? actions : defaultQuickActions;
            return Column(
              children: [
                for (var i = 0; i < items.length; i++)
                  _QuickActionButton(
                    icon: quickActionIcon(items[i].icon),
                    label: items[i].title,
                    color: _colorForIndex(theme, i),
                    onTap: () => context.go(items[i].targetRoute),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () async {
            await ref.read(authControllerProvider.notifier).logout();
            if (context.mounted) {
              context.go(AppRoutes.login);
            }
          },
          icon: const Icon(Icons.logout),
          label: const Text('Cerrar sesión'),
        ),
      ],
    );
  }

  String _initials(String value) {
    final parts = value.trim().split(' ');
    if (parts.length == 1) {
      return value.substring(0, 2).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Color _colorForIndex(ThemeData theme, int index) {
    final palette = [
      theme.colorScheme.primary,
      Colors.teal,
      Colors.green,
      Colors.indigo,
      Colors.deepPurple,
      Colors.orange,
      Colors.redAccent,
    ];
    return palette[index % palette.length];
  }
}

class _ProfileError extends ConsumerWidget {
  const _ProfileError({required this.error});
  final String error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(error, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed:
                  () => ref.read(profileControllerProvider.notifier).refresh(),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.stats});
  final List<_ProfileStat> stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children:
          stats
              .map(
                (stat) => Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          Text(
                            stat.value,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(stat.label),
                        ],
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
    );
  }
}

class _ProfileStat {
  const _ProfileStat({required this.label, required this.value});
  final String label;
  final String value;
}

class _ProgressSection extends StatelessWidget {
  const _ProgressSection({
    required this.percentage,
    required this.remainingXp,
    required this.level,
  });
  final double percentage;
  final int remainingXp;
  final int level;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Progreso al nivel ${level + 1}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: percentage,
              minHeight: 10,
              borderRadius: BorderRadius.circular(12),
            ),
            const SizedBox(height: 8),
            Text(
              '$remainingXp XP restantes',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.items});
  final String title;
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(item.$1, style: theme.textTheme.bodyMedium),
                    Text(
                      item.$2,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withValues(alpha: 0.15),
          foregroundColor: color.darken(),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: onTap,
        child: Row(
          children: [
            Icon(icon, color: color.darken()),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

extension on Color {
  Color darken([double amount = .2]) {
    final hsl = HSLColor.fromColor(this);
    final hslDark = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));
    return hslDark.toColor();
  }
}
