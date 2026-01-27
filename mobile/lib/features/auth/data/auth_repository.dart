import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/storage/secure_storage.dart';
import '../domain/session.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = createBaseDio();
  final storage = ref.watch(secureStorageProvider);
  return AuthRepository(dio, storage);
});

class AuthRepository {
  AuthRepository(this._dio, this._storage);

  final Dio _dio;
  final FlutterSecureStorage _storage;

  static const _tokenKey = 'auth_token';
  static const _emailKey = 'auth_email';
  static const _fullNameKey = 'auth_full_name';
  static const _roleKey = 'auth_role';

  Future<Session> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    final session = Session.fromJson(response.data ?? <String, dynamic>{});
    await _persistSession(session);
    return session;
  }

  Future<Session> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/register/student',
      data: {
        'full_name': fullName,
        'email': email,
        'password': password,
      },
    );
    final session = Session.fromJson(response.data ?? <String, dynamic>{});
    await _persistSession(session);
    return session;
  }

  Future<Session?> restoreSession() async {
    final token = await _storage.read(key: _tokenKey);
    final email = await _storage.read(key: _emailKey);
    final fullName = await _storage.read(key: _fullNameKey);
    final role = await _storage.read(key: _roleKey);
    if (token == null || email == null || fullName == null || role == null) {
      return null;
    }
    return Session(token: token, email: email, fullName: fullName, role: role);
  }

  Future<void> logout() async {
    await Future.wait([
      _storage.delete(key: _tokenKey),
      _storage.delete(key: _emailKey),
      _storage.delete(key: _fullNameKey),
      _storage.delete(key: _roleKey),
    ]);
  }

  Future<void> _persistSession(Session session) async {
    await Future.wait([
      _storage.write(key: _tokenKey, value: session.token),
      _storage.write(key: _emailKey, value: session.email),
      _storage.write(key: _fullNameKey, value: session.fullName),
      _storage.write(key: _roleKey, value: session.role),
    ]);
  }
}

