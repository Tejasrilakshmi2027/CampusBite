import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';

class IntentionRepository {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  IntentionRepository({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
  })  : _apiClient = apiClient ?? ApiClient(),
        _tokenStorage = tokenStorage ?? TokenStorage();

  Future<Options> _authorizedOptions() async {
    final token = await _tokenStorage.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Your session has expired. Please log in again.');
    }

    return Options(
      headers: {'Authorization': 'Bearer $token'},
    );
  }

  Future<Map<String, dynamic>> createOrUpdateIntention({
    required String mealDate,
    required String mealSlot,
    required String category,
    required String dietaryPreference,
    required int minBudget,
    required int maxBudget,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/intentions',
        data: {
          'meal_date': mealDate,
          'meal_slot': mealSlot,
          'category': category,
          'dietary_preference': dietaryPreference,
          'min_budget': minBudget,
          'max_budget': maxBudget,
        },
        options: await _authorizedOptions(),
      );

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (error) {
      throw Exception(_extractError(error));
    }
  }

  Future<List<Map<String, dynamic>>> getMyIntentions() async {
    try {
      final response = await _apiClient.dio.get(
        '/intentions/mine',
        options: await _authorizedOptions(),
      );

      final data = response.data as List;

      return data
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } on DioException catch (error) {
      throw Exception(_extractError(error));
    }
  }

  Future<void> cancelIntention(String intentionId) async {
    try {
      await _apiClient.dio.delete(
        '/intentions/$intentionId',
        options: await _authorizedOptions(),
      );
    } on DioException catch (error) {
      throw Exception(_extractError(error));
    }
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