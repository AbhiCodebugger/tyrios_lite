import 'dart:convert';

import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:feature_auth/feature_auth.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this._dio,
    required this._tokenStore,
    required this._clearLocalData,
  });

  final Dio _dio;
  final TokenStore _tokenStore;
  final Future<void> Function() _clearLocalData;

  @override
  Future<Either<Failure, UserSession>> login({
    required String email,
    required String password,
  }) {
    return apiCall(() async {
      final res = await _dio.post<Map<String, dynamic>>(
        '/auth/token',
        data: {'email': email, 'password': password},
      );
      final tokens = TokenPair(
        accessToken: res.data!['accessToken'] as String,
        refreshToken: res.data!['refreshToken'] as String,
      );
      final session = JwtDecoder.sessionFromToken(tokens.accessToken);
      if (session == null) {
        throw const FormatException('Token has no valid role');
      }
      await _tokenStore.save(tokens);
      return session;
    });
  }

  @override
  Future<UserSession?> restoreSession() async {
    final tokens = await _tokenStore.read();
    if (tokens == null) return null;

    final session = JwtDecoder.sessionFromToken(tokens.accessToken);
    if (session == null) await logout();
    return session;
  }

  @override
  Future<void> logout() async {
    await _tokenStore.clear();
    await _clearLocalData();
  }
}
