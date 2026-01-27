import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../coins/presentation/controllers/coin_balance_controller.dart';
import '../../../common/presentation/widgets/app_back_button.dart';
import '../../../profile/domain/profile.dart';
import '../../../profile/presentation/controllers/profile_controller.dart';
import '../../data/questions_repository.dart';
import '../../domain/question.dart';
import '../../domain/question_credits.dart';
import '../controllers/question_credits_controller.dart';
import '../controllers/question_list_controller.dart';

class QuestionsScreen extends ConsumerStatefulWidget {
  const QuestionsScreen({super.key});

  @override
  ConsumerState<QuestionsScreen> createState() => _QuestionsScreenState();
}

class _QuestionsScreenState extends ConsumerState<QuestionsScreen> {
  String? _selectedCategory;
  bool _isCreating = false;
  final TextEditingController _answerController = TextEditingController();

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final creditsAsync = ref.watch(questionCreditsControllerProvider);
    final questionsAsync = ref.watch(questionListControllerProvider);
    final profileAsync = ref.watch(profileControllerProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Sistema de Preguntas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _refreshAll(),
          ),
        ],
      ),
      floatingActionButton: _buildFab(profileAsync.valueOrNull),
      body: RefreshIndicator(
        onRefresh: () => _refreshAll(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            creditsAsync.when(
              data: (credits) => _CreditsCard(credits: credits),
              loading:
                  () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  ),
              error:
                  (error, _) => _ErrorCard(
                    message: error.toString(),
                    onRetry: _refreshCredits,
                  ),
            ),
            const SizedBox(height: 12),
            questionsAsync.when(
              loading:
                  () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
              error:
                  (error, _) => _ErrorCard(
                    message: error.toString(),
                    onRetry: _refreshQuestions,
                  ),
              data: (questions) {
                final categories = _buildCategories(questions);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      children:
                          categories
                              .map(
                                (category) => FilterChip(
                                  label: Text(category ?? 'Todas'),
                                  selected: category == _selectedCategory,
                                  onSelected:
                                      (_) => _onCategorySelected(category),
                                ),
                              )
                              .toList(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Tu perfil de aprendizaje',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    if (questions.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text('No hay preguntas disponibles'),
                        ),
                      )
                    else
                      for (final q in questions)
                        _QuestionCard(
                          question: q,
                          onAnswer: () => _answerQuestion(q),
                        ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  List<String?> _buildCategories(List<Question> questions) {
    final values = {null, ...questions.map((q) => q.category)};
    return values.toList();
  }

  Future<void> _onCategorySelected(String? category) async {
    setState(() => _selectedCategory = category);
    await ref
        .read(questionListControllerProvider.notifier)
        .setCategory(category);
  }

  Future<void> _refreshAll() async {
    await Future.wait([_refreshCredits(), _refreshQuestions()]);
  }

  Future<void> _refreshCredits() =>
      ref.read(questionCreditsControllerProvider.notifier).refresh();

  Future<void> _refreshQuestions() =>
      ref.read(questionListControllerProvider.notifier).refresh();

  Future<void> _answerQuestion(Question question) async {
    final repository = ref.read(questionsRepositoryProvider);
    _answerController
      ..text = ''
      ..selection = const TextSelection.collapsed(offset: 0);
    final answer = await showDialog<String>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text('Responder "${question.title}"'),
            content: TextField(
              controller: _answerController,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Escribe tu respuesta',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () {
                  final value = _answerController.text.trim();
                  if (value.isEmpty) return;
                  Navigator.of(context).pop(value);
                },
                child: const Text('Enviar'),
              ),
            ],
          ),
    );
    if (answer == null || !mounted) return;

    try {
      final result = await repository.answerQuestion(
        question.id,
        answer: answer,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Respuesta enviada. +${result.creditsAwarded} créditos, +${result.coinsAwarded} coins',
          ),
        ),
      );
      await Future.wait([
        _refreshCredits(),
        ref.read(coinBalanceControllerProvider.notifier).refresh(),
      ]);
    } on DioException catch (error) {
      if (!mounted) return;
      final detail = error.response?.data;
      final message =
          detail is Map && detail['detail'] is String
              ? detail['detail'] as String
              : error.message ?? 'Error al responder';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Widget? _buildFab(Profile? profile) {
    if (profile == null) return null;
    final role = profile.role.toLowerCase();
    if (role == 'student') return null;
    return FloatingActionButton.extended(
      onPressed: _isCreating ? null : () => _showCreateDialog(),
      icon: const Icon(Icons.add),
      label: const Text('Crear pregunta'),
    );
  }

  Future<void> _showCreateDialog() async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final bodyController = TextEditingController();
    final categoryController = TextEditingController(
      text: _selectedCategory ?? '',
    );
    final rewardCreditsController = TextEditingController(text: '0');
    final rewardCoinsController = TextEditingController(text: '0');
    List<String> options = [];
    String type = 'open';

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: const Text('Nueva pregunta'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: titleController,
                        decoration: const InputDecoration(labelText: 'Título'),
                        validator:
                            (value) =>
                                value == null || value.isEmpty
                                    ? 'Requerido'
                                    : null,
                      ),
                      TextFormField(
                        controller: bodyController,
                        decoration: const InputDecoration(
                          labelText: 'Descripción / cuerpo',
                        ),
                        minLines: 2,
                        maxLines: 4,
                        validator:
                            (value) =>
                                value == null || value.isEmpty
                                    ? 'Requerido'
                                    : null,
                      ),
                      TextFormField(
                        controller: categoryController,
                        decoration: const InputDecoration(
                          labelText: 'Categoría',
                        ),
                      ),
                      DropdownButtonFormField<String>(
                        value: type,
                        items: const [
                          DropdownMenuItem(
                            value: 'open',
                            child: Text('Abierta'),
                          ),
                          DropdownMenuItem(
                            value: 'choice',
                            child: Text('Selección única'),
                          ),
                        ],
                        onChanged:
                            (value) =>
                                setModalState(() => type = value ?? 'open'),
                        decoration: const InputDecoration(labelText: 'Tipo'),
                      ),
                      if (type == 'choice')
                        TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'Opciones (separadas por coma)',
                          ),
                          onChanged: (value) {
                            options =
                                value
                                    .split(',')
                                    .map((e) => e.trim())
                                    .where((e) => e.isNotEmpty)
                                    .toList();
                          },
                        ),
                      TextFormField(
                        controller: rewardCreditsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Créditos',
                        ),
                      ),
                      TextFormField(
                        controller: rewardCoinsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Coins'),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    Navigator.of(context).pop();
                    await _createQuestion(
                      title: titleController.text.trim(),
                      body: bodyController.text.trim(),
                      category:
                          categoryController.text.trim().isEmpty
                              ? 'General'
                              : categoryController.text.trim(),
                      type: type,
                      options: type == 'choice' ? options : null,
                      rewardCredits:
                          int.tryParse(rewardCreditsController.text) ?? 0,
                      rewardCoins:
                          int.tryParse(rewardCoinsController.text) ?? 0,
                    );
                  },
                  child: const Text('Crear'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    bodyController.dispose();
    categoryController.dispose();
    rewardCreditsController.dispose();
    rewardCoinsController.dispose();
  }

  Future<void> _createQuestion({
    required String title,
    required String body,
    required String category,
    required String type,
    List<String>? options,
    required int rewardCredits,
    required int rewardCoins,
  }) async {
    setState(() => _isCreating = true);
    final repository = ref.read(questionsRepositoryProvider);
    try {
      await repository.createQuestion(
        title: title,
        body: body,
        category: category,
        type: type,
        options: options,
        rewardCredits: rewardCredits,
        rewardCoins: rewardCoins,
      );
      await _refreshQuestions();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pregunta creada correctamente.')),
        );
      }
    } on DioException catch (error) {
      if (!mounted) return;
      final detail = error.response?.data;
      final message =
          detail is Map && detail['detail'] is String
              ? detail['detail'] as String
              : error.message ?? 'Error al crear';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }
}

class _CreditsCard extends StatelessWidget {
  const _CreditsCard({required this.credits});

  final QuestionCredits credits;

  @override
  Widget build(BuildContext context) {
    final progress = (credits.balance / credits.requiredForChat).clamp(
      0.0,
      1.0,
    );
    final remaining = (credits.requiredForChat - credits.balance).clamp(
      0,
      credits.requiredForChat,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Créditos para chat'),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              borderRadius: BorderRadius.circular(12),
            ),
            const SizedBox(height: 8),
            Text(
              '${credits.balance} / ${credits.requiredForChat} • Necesitas $remaining créditos más para usar el chat',
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.question, required this.onAnswer});

  final Question question;
  final VoidCallback onAnswer;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  question.category,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '+${question.rewardCredits} créditos',
                  style: const TextStyle(color: Colors.teal),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (question.isGlobal)
              const Text(
                'Disponible para todos los grupos',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: -4,
                children:
                    question.groups
                        .map(
                          (group) => Chip(
                            visualDensity: VisualDensity.compact,
                            labelStyle: const TextStyle(fontSize: 12),
                            label: Text(group.name),
                          ),
                        )
                        .toList(),
              ),
            const SizedBox(height: 8),
            Text(
              question.title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(question.body),
            const SizedBox(height: 12),
            FilledButton(onPressed: onAnswer, child: const Text('Responder')),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.error.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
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
