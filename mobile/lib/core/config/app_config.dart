import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Carga centralizada de variables de entorno u otras configuraciones remotas.
class AppConfig {
  AppConfig._();

  static final AppConfig instance = AppConfig._();

  bool _loaded = false;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final fileName = kReleaseMode ? 'assets/env/.env.production' : 'assets/env/.env.development';
    await dotenv.load(fileName: fileName);
    _loaded = true;
  }

  String get apiBaseUrl => dotenv.get('API_BASE_URL', fallback: 'https://api.dev.uisgo.com');
  String get openAiKey => dotenv.get('OPENAI_API_KEY', fallback: '');
}
