import 'package:financial_health_app/data/models/category_model.dart';

class TransactionModel {
  final int id;
  final String description;
  final double amount;
  final String type;
  final DateTime date;
  final CategoryModel category;

  TransactionModel({
    required this.id,
    required this.description,
    required this.amount,
    required this.type,
    required this.date,
    required this.category,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'],
      description: json['description'],
      amount: double.parse(json['amount']),
      type: json['type'],
      date: DateTime.parse(json['date']),
      category: CategoryModel.fromJson(json['category']),
    );
  }
}
