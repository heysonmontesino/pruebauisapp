import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../common/presentation/widgets/app_back_button.dart';
import '../../../prompts/presentation/widgets/wellness_prompt_banner.dart';
import '../../domain/wellness_center.dart';
import '../../domain/wellness_turn.dart';
import '../controllers/wellness_centers_controller.dart';
import '../controllers/wellness_turns_controller.dart';

class WellnessScreen extends ConsumerWidget {
  const WellnessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final centersAsync = ref.watch(wellnessCentersControllerProvider);
    final turnsAsync = ref.watch(wellnessTurnsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Bienestar UIS Go'),
        actions: [
          IconButton(
            onPressed: () => _refreshAll(ref),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.event_available),
        label: const Text('Solicitar turno'),
        onPressed: () => _scheduleTurn(context, ref, centersAsync.valueOrNull),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refreshAll(ref),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const WellnessPromptBanner(screen: 'wellness'),
            centersAsync.when(
              data: (centers) => _CentersHeader(centers: centers),
              loading:
                  () => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
              error: (error, _) => _ErrorCard(message: error.toString()),
            ),
            const SizedBox(height: 12),
            turnsAsync.when(
              data: (turns) => _TurnsSection(turns: turns),
              loading:
                  () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  ),
              error: (error, _) => _ErrorCard(message: error.toString()),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _scheduleTurn(
    BuildContext context,
    WidgetRef ref,
    List<WellnessCenter>? centers,
  ) async {
    if (centers == null || centers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay centros disponibles.')),
      );
      return;
    }
    final result = await showModalBottomSheet<_TurnRequest>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _TurnRequestSheet(centers: centers),
    );
    if (result == null) return;

    try {
      await ref
          .read(wellnessTurnsControllerProvider.notifier)
          .createTurn(
            centerId: result.centerId,
            scheduledAt: result.scheduledAt,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Turno registrado.')));
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _refreshAll(WidgetRef ref) async {
    ref
      ..invalidate(wellnessCentersControllerProvider)
      ..invalidate(wellnessTurnsControllerProvider);
  }
}

class _CentersHeader extends StatelessWidget {
  const _CentersHeader({required this.centers});

  final List<WellnessCenter> centers;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Centros disponibles',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            for (final center in centers.take(3))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.location_on, color: primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            center.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (center.description != null)
                            Text(
                              center.description!,
                              style: const TextStyle(color: Colors.black54),
                            ),
                          if (center.contact?['phone'] != null)
                            Text(
                              'Tel: ${center.contact!['phone']}',
                              style: const TextStyle(color: Colors.black54),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (centers.length > 3)
              Text(
                '+${centers.length - 3} centros más',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}

class _TurnsSection extends StatelessWidget {
  const _TurnsSection({required this.turns});

  final List<WellnessTurn> turns;

  @override
  Widget build(BuildContext context) {
    if (turns.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: const [
              Icon(Icons.event_busy, size: 48, color: Colors.grey),
              SizedBox(height: 12),
              Text('Aún no tienes turnos. Solicita uno con el botón inferior.'),
            ],
          ),
        ),
      );
    }

    final formatter = DateFormat.yMMMMd('es').add_jm();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Mis turnos', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final turn in turns)
          Card(
            color: turn.status == 'waiting' ? const Color(0xFF0BA360) : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatter.format(turn.scheduledAt.toLocal()),
                    style: TextStyle(
                      color:
                          turn.status == 'waiting'
                              ? Colors.white
                              : Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Estado: ${turn.status}',
                    style: TextStyle(
                      color:
                          turn.status == 'waiting'
                              ? Colors.white70
                              : Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed:
                        turn.qrToken != null
                            ? () => _showQr(context, turn.qrToken!)
                            : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          turn.status == 'waiting'
                              ? Colors.white
                              : Theme.of(context).colorScheme.primary,
                      side: BorderSide(
                        color:
                            turn.status == 'waiting'
                                ? Colors.white
                                : Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    icon: const Icon(Icons.qr_code_2),
                    label: const Text('Mostrar QR'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _showQr(BuildContext context, String token) {
    showDialog<void>(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Código QR'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.qr_code_2,
                  size: 120,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 12),
                SelectableText(token, textAlign: TextAlign.center),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
            ],
          ),
    );
  }
}

class _TurnRequest {
  const _TurnRequest({required this.centerId, required this.scheduledAt});

  final String centerId;
  final DateTime scheduledAt;
}

class _TurnRequestSheet extends StatefulWidget {
  const _TurnRequestSheet({required this.centers});

  final List<WellnessCenter> centers;

  @override
  State<_TurnRequestSheet> createState() => _TurnRequestSheetState();
}

class _TurnRequestSheetState extends State<_TurnRequestSheet> {
  String? _centerId;
  DateTime? _scheduledAt;

  @override
  void initState() {
    super.initState();
    _centerId = widget.centers.first.id;
    _scheduledAt = DateTime.now().add(const Duration(hours: 1));
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: padding),
      child: DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder:
            (_, controller) => SingleChildScrollView(
              controller: controller,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Solicitar nuevo turno',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _centerId,
                    decoration: const InputDecoration(labelText: 'Centro'),
                    items: [
                      for (final center in widget.centers)
                        DropdownMenuItem(
                          value: center.id,
                          child: Text(center.name),
                        ),
                    ],
                    onChanged: (value) => setState(() => _centerId = value),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Fecha y hora'),
                    subtitle: Text(
                      DateFormat.yMMMMd(
                        'es',
                      ).add_jm().format(_scheduledAt!.toLocal()),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit_calendar),
                      onPressed: _pickDateTime,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed:
                        _centerId == null || _scheduledAt == null
                            ? null
                            : () {
                              Navigator.of(context).pop(
                                _TurnRequest(
                                  centerId: _centerId!,
                                  scheduledAt: _scheduledAt!,
                                ),
                              );
                            },
                    child: const Text('Confirmar turno'),
                  ),
                ],
              ),
            ),
      ),
    );
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledAt ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
    );
    if (date == null) return;
    if (!mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledAt ?? now),
    );
    if (time == null) return;
    if (!mounted) return;

    setState(() {
      _scheduledAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              'Ocurrió un error',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
