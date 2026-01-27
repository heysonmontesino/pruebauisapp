import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../coins/presentation/controllers/coin_balance_controller.dart';
import '../../../common/presentation/widgets/app_back_button.dart';
import '../../domain/activity_summary.dart';
import '../controllers/activities_controller.dart';

class ActivitiesScreen extends ConsumerWidget {
  const ActivitiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activitiesAsync = ref.watch(activitiesControllerProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Mis actividades'),
        actions: [
          IconButton(
            onPressed:
                () => ref.read(activitiesControllerProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh:
            () => ref.read(activitiesControllerProvider.notifier).refresh(),
        child: activitiesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error:
              (error, _) => _ActivitiesError(
                message: error.toString(),
                onRetry:
                    () =>
                        ref
                            .read(activitiesControllerProvider.notifier)
                            .refresh(),
              ),
          data: (activities) {
            if (activities.isEmpty) {
              return const Center(
                child: Text('No tienes actividades asignadas por ahora.'),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: activities.length,
              itemBuilder:
                  (_, index) => _ActivityCard(
                    activity: activities[index],
                    onRespond:
                        () => _handleAnswer(context, ref, activities[index]),
                  ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _handleAnswer(
    BuildContext context,
    WidgetRef ref,
    ActivitySummary activity,
  ) async {
    final notifier = ref.read(activitiesControllerProvider.notifier);
    final result = await showModalBottomSheet<_ActivityAnswer>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AnswerSheet(activity: activity),
    );
    if (result == null) return;

    try {
      await notifier.submitAndRefresh(
        activity: activity,
        selectedOptions: result.selectedOptions,
        textAnswer: result.textAnswer,
      );
      await ref.read(coinBalanceControllerProvider.notifier).refresh();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Respuesta enviada correctamente.')),
        );
      }
    } on DioException catch (error) {
      final detail = error.response?.data;
      final message =
          detail is Map && detail['detail'] is String
              ? detail['detail'] as String
              : error.message ?? 'Error al enviar tu respuesta';
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }
}

class _ActivitiesError extends StatelessWidget {
  const _ActivitiesError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: onRetry, child: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.activity, required this.onRespond});

  final ActivitySummary activity;
  final VoidCallback onRespond;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat.MMMd('es').add_Hm();
    final start =
        activity.startAt != null
            ? dateFormat.format(activity.startAt!)
            : 'Disponible';
    final end =
        activity.endAt != null
            ? dateFormat.format(activity.endAt!)
            : 'Sin fecha límite';
    final canRespond = activity.status == 'published';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    activity.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Chip(label: Text(activity.status)),
              ],
            ),
            if (activity.description != null) ...[
              const SizedBox(height: 8),
              Text(activity.description!),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 16),
                const SizedBox(width: 4),
                Expanded(child: Text('$start — $end')),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.stars, size: 18, color: Colors.amber),
                const SizedBox(width: 4),
                Text('+${activity.coinsOnComplete} coins'),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: canRespond ? onRespond : null,
              icon: const Icon(Icons.edit_document),
              label: const Text('Responder'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityAnswer {
  _ActivityAnswer({this.selectedOptions, this.textAnswer});

  final List<int>? selectedOptions;
  final String? textAnswer;
}

class _AnswerSheet extends StatefulWidget {
  const _AnswerSheet({required this.activity});

  final ActivitySummary activity;

  @override
  State<_AnswerSheet> createState() => _AnswerSheetState();
}

class _AnswerSheetState extends State<_AnswerSheet> {
  int? _selectedIndex;
  final _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder:
            (_, controller) => SingleChildScrollView(
              controller: controller,
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Text(
                    widget.activity.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(widget.activity.questionText),
                  const SizedBox(height: 16),
                  if (widget.activity.type == 'quiz_single' &&
                      widget.activity.questionOptions != null)
                    ..._buildOptions()
                  else
                    TextField(
                      controller: _textController,
                      minLines: 3,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText: 'Tu respuesta',
                      ),
                    ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _canSubmit() ? _submit : null,
                    child: const Text('Enviar respuesta'),
                  ),
                ],
              ),
            ),
      ),
    );
  }

  List<Widget> _buildOptions() {
    return [
      for (int i = 0; i < widget.activity.questionOptions!.length; i++)
        RadioListTile<int>(
          value: i,
          groupValue: _selectedIndex,
          onChanged: (value) => setState(() => _selectedIndex = value),
          title: Text(widget.activity.questionOptions![i].toString()),
        ),
    ];
  }

  bool _canSubmit() {
    if (widget.activity.type == 'quiz_single') {
      return _selectedIndex != null;
    }
    return _textController.text.trim().isNotEmpty;
  }

  void _submit() {
    Navigator.of(context).pop(
      _ActivityAnswer(
        selectedOptions: _selectedIndex != null ? [_selectedIndex!] : null,
        textAnswer:
            _textController.text.trim().isEmpty
                ? null
                : _textController.text.trim(),
      ),
    );
  }
}
