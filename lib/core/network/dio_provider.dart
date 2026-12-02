import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/environment.dart';
import '../../features/auth/services/auth_storage.dart';

/// Chamadas sem sessão: não levam o token guardado.
const _publicPaths = {
  '/auth/login',
  '/auth/forgot-password',
  '/auth/reset-password',
};

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: Environment.apiBaseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (!_publicPaths.contains(options.path)) {
          final token =
              await ref.read(secureStorageProvider).read(key: authTokenKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
        }
        handler.next(options);
      },
    ),
  );
  return dio;
});
