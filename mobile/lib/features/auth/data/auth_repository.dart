import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';

class AuthRepository {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  AuthRepository({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
  })  : _apiClient = apiClient ?? ApiClient(),
        _tokenStorage = tokenStorage ?? TokenStorage();

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String campusId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/auth/register',
        data: {
          'name': name,
          'email': email,
          'password': password,
          'role': 'student',
          'campus_id': campusId,
        },
      );

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (error) {
      throw Exception(_extractError(error));
    }
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/auth/login',
        data: {
          'email': email,
          'password': password,
        },
      );

      final data = Map<String, dynamic>.from(response.data);
      final token = data['access_token'];

      if (token == null || token.toString().isEmpty) {
        throw Exception('The server did not return an access token.');
      }

      await _tokenStorage.saveToken(token.toString());

      return data;
    } on DioException catch (error) {
      throw Exception(_extractError(error));
    }
  }

  Future<Map<String, dynamic>> getProfile() async {
    final token = await _tokenStorage.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('No active login session.');
    }

    try {
      final response = await _apiClient.dio.get(
        '/auth/me',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        await logout();
      }

      throw Exception(_extractError(error));
    }
  }

  Future<void> logout() async {
    await _tokenStorage.clearToken();
  }

  Future<bool> hasToken() async {
    final token = await _tokenStorage.getToken();
    return token != null && token.isNotEmpty;
  }

  String _extractError(DioException error) {
    final response = error.response;

    if (response?.data is Map) {
      final detail = response!.data['detail'];

      if (detail is String) return detail;

      if (detail is List) {
        return detail
            .map((item) => item['msg'] ?? item.toString())
            .join(', ');
      }
    }

    return error.message ?? 'Unable to connect to CampusBite server.';
  }
}