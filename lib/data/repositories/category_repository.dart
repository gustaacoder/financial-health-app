import 'package:dio/dio.dart';
import 'package:financial_health_app/core/network/api_client.dart';
import 'package:financial_health_app/data/models/category_model.dart';

class CategoryRepository {
  final ApiClient _apiClient;

  CategoryRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<List<CategoryModel>> getCategories() async {
    try {
      final response = await _apiClient.dio.get('categories');
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        return data.map((json) => CategoryModel.fromJson(json)).toList();
      }
      return [];
    } on DioException catch (e) {
      print('Failed to load categories: $e');
      throw Exception('Failed to load categories: $e');
    }
  }
}
