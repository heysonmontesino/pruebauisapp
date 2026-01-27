import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../config/app_config.dart';

Dio createBaseDio() {
  final baseOptions = BaseOptions(
    baseUrl: AppConfig.instance.apiBaseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    contentType: 'application/json',
  );

  final dio = Dio(baseOptions);
  if (!kReleaseMode) {
    dio.interceptors.add(LogInterceptor(requestBody: true, responseBody: true));
  }
  return dio;
}

final dioProvider = Provider<Dio>((ref) {
  final session = ref.watch(authSessionProvider);
  final dio = createBaseDio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = session?.token;
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (error, handler) {
        if (error.response?.statusCode == 401 && session != null) {
          ref.read(authControllerProvider.notifier).logout();
        }
        return handler.next(error);
      },
    ),
  );
  return dio;
});
