import 'package:financial_health_app/data/models/transaction_model.dart';
import 'package:financial_health_app/data/providers/auth_provider.dart';
import 'package:financial_health_app/data/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';

enum DashboardStatus {
  initial,
  loading,
  loaded,
  error,
}

class DashboardProvider with ChangeNotifier {
  final TransactionRepository _transactionRepository;
  final AuthProvider _authProvider;

  DashboardStatus _status = DashboardStatus.initial;
  List<TransactionModel> _transactions = [];
  double _totalBalance = 0.0;
  String _errorMessage = '';

  DashboardProvider({
    required TransactionRepository transactionRepository,
    required AuthProvider authProvider,
  })  : _transactionRepository = transactionRepository,
        _authProvider = authProvider;

  DashboardStatus get status => _status;
  List<TransactionModel> get transactions => _transactions;
  double get totalBalance => _totalBalance;
  String get errorMessage => _errorMessage;

  Future<void> fetchDashboardData() async {
    _status = DashboardStatus.loading;
    notifyListeners();

    final userId = _authProvider.userId;

    if (userId == null) {
      _status = DashboardStatus.error;
      _errorMessage = 'Usuário não autenticado. Impossível carregar transações.';
      notifyListeners();
      return;
    }

    try {
      _transactions = await _transactionRepository.getTransactions(userId);
      _calculateTotalBalance();
      _status = DashboardStatus.loaded;
    } catch (e) {
      _status = DashboardStatus.error;
      _errorMessage = 'Falha ao carregar os dados do dashboard.';
      print(e);
    }
    notifyListeners();
  }

  void _calculateTotalBalance() {
    _totalBalance = _transactions.fold(0.0, (sum, item) {
      return item.type == 'income' ? sum + item.amount : sum - item.amount;
    });
  }

  Map<String, double> get expensesByCategory {
    final Map<String, double> data = {};
    final expenseTransactions = _transactions.where((t) => t.type == 'expense');

    for (var transaction in expenseTransactions) {
      final categoryName = transaction.category.name;
      data.update(categoryName, (value) => value + transaction.amount, ifAbsent: () => transaction.amount);
    }
    return data;
  }

    Map<String, Map<String, dynamic>> get categoryDetails {
    final Map<String, Map<String, dynamic>> data = {};
    final expenseTransactions = _transactions.where((t) => t.type == 'expense');

    for (var transaction in expenseTransactions) {
      final categoryName = transaction.category.name;
      data.putIfAbsent(categoryName, () => {
        'color': transaction.category.color,
        'icon': transaction.category.icon,
        'amount': 0.0,
      });
      data[categoryName]!['amount'] += transaction.amount;
    }
    return data;
  }
}
