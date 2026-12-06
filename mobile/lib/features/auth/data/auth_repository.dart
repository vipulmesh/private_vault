import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/token_store.dart';

class AuthRepository {
  AuthRepository(this.api, this.tokenStore);

  final ApiClient api;
  final TokenStore tokenStore;

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    await _authenticate('/api/v1/auth/register', {
      'username': username,
      'email': email,
      'password': password,
    });
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    await _authenticate('/api/v1/auth/login', {
      'email': email,
      'password': password,
    });
  }

  Future<void> _authenticate(String path, Map<String, dynamic> body) async {
    try {
      final response = await api.dio.post(path, data: body);
      final token = response.data['accessToken'] as String?;
      if (token == null || token.isEmpty) {
        throw Exception('Server did not return an access token');
      }
      await tokenStore.saveToken(token);
    } on DioException catch (error) {
      throw Exception(api.errorMessage(error));
    }
  }

  Future<bool> isLoggedIn() async =>
      (await tokenStore.readToken())?.isNotEmpty == true;

  Future<void> logout() async {
    try {
      await api.dio.post('/api/v1/auth/logout');
    } catch (_) {
      // Logout is also local: the stateless JWT is discarded below.
    }
    await tokenStore.clear();
  }
}
