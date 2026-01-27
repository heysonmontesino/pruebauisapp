import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/wellness_prompt_local_storage.dart';
import '../../data/wellness_prompt_repository.dart';
import '../../domain/wellness_prompt.dart';

@immutable
class WellnessPromptState {
  const WellnessPromptState({
    required this.screen,
    required this.prompt,
  });

  final String screen;
  final WellnessPrompt? prompt;
}

final wellnessPromptControllerProvider = AsyncNotifierProviderFamily<WellnessPromptController, WellnessPromptState, String>(
  WellnessPromptController.new,
);

class WellnessPromptController extends FamilyAsyncNotifier<WellnessPromptState, String> {
  late final WellnessPromptRepository _repository;
  late final WellnessPromptLocalStorage _storage;

  @override
  Future<WellnessPromptState> build(String screen) async {
    _repository = ref.watch(wellnessPromptRepositoryProvider);
    _storage = await WellnessPromptLocalStorage.create();
    final prompts = await _repository.fetchPrompts(screen);
    WellnessPrompt? selected;
    for (final prompt in prompts) {
      if (_shouldShowPrompt(prompt)) {
        selected = prompt;
        break;
      }
    }
    return WellnessPromptState(screen: screen, prompt: selected);
  }

  Future<void> submitResponse({required String promptId, required String moodValue}) async {
    await _repository.recordMood(promptId: promptId, moodValue: moodValue);
    await _storage.recordResponse(promptId, DateTime.now());
    state = AsyncValue.data(WellnessPromptState(screen: arg, prompt: null));
  }

  bool _shouldShowPrompt(WellnessPrompt prompt) {
    final lastResponse = _storage.lastResponse(prompt.id);
    if (lastResponse == null) return true;

    final frequency = prompt.frequency.toLowerCase();
    switch (frequency) {
      case 'once':
        return false;
      case 'daily':
        return !DateUtils.isSameDay(DateTime.now(), lastResponse);
      case 'dismiss_daily':
        final lastDismiss = _storage.lastDismiss(prompt.id);
        if (lastDismiss == null) return true;
        return !DateUtils.isSameDay(DateTime.now(), lastDismiss);
      case 'session':
      default:
        return true;
    }
  }

  Future<void> dismissPrompt() async {
    final prompt = state.value?.prompt;
    if (prompt == null) return;
    if (prompt.frequency.toLowerCase() == 'dismiss_daily') {
      await _storage.recordDismiss(prompt.id, DateTime.now());
    }
    state = AsyncValue.data(WellnessPromptState(screen: arg, prompt: null));
  }
}

