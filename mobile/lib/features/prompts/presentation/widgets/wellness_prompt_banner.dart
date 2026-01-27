import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/wellness_prompt_controller.dart';

class WellnessPromptBanner extends ConsumerWidget {
  const WellnessPromptBanner({super.key, required this.screen});

  final String screen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final promptAsync = ref.watch(wellnessPromptControllerProvider(screen));
    return promptAsync.maybeWhen(
      data: (state) {
        final prompt = state.prompt;
        if (prompt == null) return const SizedBox.shrink();
        return Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        prompt.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => _dismiss(ref),
                    ),
                  ],
                ),
                if (prompt.description != null) ...[
                  const SizedBox(height: 8),
                  Text(prompt.description!),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: prompt.options
                      .map(
                        (option) => FilledButton.tonal(
                          onPressed: () => _submit(ref, prompt.id, option),
                          child: Text(option),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }

  Future<void> _submit(WidgetRef ref, String promptId, String option) {
    return ref.read(wellnessPromptControllerProvider(screen).notifier).submitResponse(promptId: promptId, moodValue: option);
  }

  Future<void> _dismiss(WidgetRef ref) {
    return ref.read(wellnessPromptControllerProvider(screen).notifier).dismissPrompt();
  }
}

