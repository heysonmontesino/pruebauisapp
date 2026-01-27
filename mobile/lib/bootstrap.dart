import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/app.dart';
import 'core/config/app_config.dart';
import 'core/logging/app_logger.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.instance.ensureLoaded();
  await initializeDateFormatting('es');
  AppLogger.configure();
  FlutterError.onError = (details) {
    AppLogger.instance.e(
      'Flutter error',
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  runApp(const ProviderScope(child: UISGoApp()));
}
