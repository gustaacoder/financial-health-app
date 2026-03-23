import 'package:dio/dio.dart';
import 'package:financial_health_app/core/network/api_client.dart';
import 'package:financial_health_app/data/models/transaction_model.dart';
import 'package:intl/intl.dart';

class TransactionRepository {
  final ApiClient _apiClient;

  TransactionRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<List<TransactionModel>> getTransactions(int userId) async {
    try {
      final response = await _apiClient.dio.get('transactions/$userId');
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        return data.map((json) => TransactionModel.fromJson(json)).toList();
      }
      return [];
    } on DioException catch (e) {
      print('Failed to load transactions: $e');
      throw Exception('Failed to load transactions: $e');
    }
  }

  Future<bool> createTransaction({
    required String description,
    required double amount,
    required String type,
    required DateTime date,
    required int categoryId,
    required int userId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        'transactions/create',
        data: {
          'user_id': userId,
          'description': description,
          'amount': amount,
          'type': type,
          'date': DateFormat('yyyy-MM-dd').format(date),
          'category_id': categoryId,
        },
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } on DioException catch (e) {
      print('Failed to create transaction: $e');
      return false;
    }
  }
}
