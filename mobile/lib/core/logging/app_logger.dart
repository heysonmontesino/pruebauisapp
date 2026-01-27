import 'package:logger/logger.dart';

/// Logger centralizado para controlar formato y nivel por ambiente.
class AppLogger {
  AppLogger._(this._logger);

  final Logger _logger;

  static late AppLogger instance;

  static void configure({Level level = Level.debug}) {
    instance = AppLogger._(
      Logger(
        level: level,
        printer: PrettyPrinter(
          methodCount: 0,
          colors: true,
          printEmojis: true,
          dateTimeFormat: DateTimeFormat.dateAndTime,
        ),
      ),
    );
  }

  void d(String message, {dynamic error, StackTrace? stackTrace}) =>
      _logger.d(message, error: error, stackTrace: stackTrace);

  void i(String message, {dynamic error, StackTrace? stackTrace}) =>
      _logger.i(message, error: error, stackTrace: stackTrace);

  void w(String message, {dynamic error, StackTrace? stackTrace}) =>
      _logger.w(message, error: error, stackTrace: stackTrace);

  void e(String message, {dynamic error, StackTrace? stackTrace}) =>
      _logger.e(message, error: error, stackTrace: stackTrace);
}
