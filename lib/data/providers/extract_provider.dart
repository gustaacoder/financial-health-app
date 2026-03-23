import 'package:financial_health_app/data/models/transaction_model.dart';
import 'package:financial_health_app/data/providers/auth_provider.dart';
import 'package:financial_health_app/data/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum ExtractStatus {
  initial,
  loading,
  loaded,
  error,
}

class ExtractProvider with ChangeNotifier {
  final TransactionRepository _transactionRepository;
  final AuthProvider _authProvider;

  ExtractStatus _status = ExtractStatus.initial;
  List<TransactionModel> _allTransactions = [];
  List<TransactionModel> _filteredTransactions = [];
  String _errorMessage = '';
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  ExtractProvider({
    required TransactionRepository transactionRepository,
    required AuthProvider authProvider,
  })  : _transactionRepository = transactionRepository,
        _authProvider = authProvider;

  ExtractStatus get status => _status;
  List<TransactionModel> get filteredTransactions => _filteredTransactions;
  String get errorMessage => _errorMessage;
  int get selectedMonth => _selectedMonth;
  int get selectedYear => _selectedYear;

  void setSelectedMonth(int month) {
    if (month != _selectedMonth) {
      _selectedMonth = month;
      _filterTransactionsByMonth();
      notifyListeners();
    }
  }

  Future<void> fetchAndProcessTransactions() async {
    _status = ExtractStatus.loading;
    notifyListeners();

    final userId = _authProvider.userId;
    if (userId == null) {
      _status = ExtractStatus.error;
      _errorMessage = 'Usuário não autenticado. Impossível carregar transações.';
      notifyListeners();
      return;
    }

    try {
      _allTransactions = await _transactionRepository.getTransactions(userId);
      _filterTransactionsByMonth();
      _status = ExtractStatus.loaded;
    } catch (e) {
      _status = ExtractStatus.error;
      _errorMessage = 'Falha ao carregar o extrato.';
      print(e);
    }
    notifyListeners();
  }

  void _filterTransactionsByMonth() {
    _filteredTransactions = _allTransactions.where((t) {
      return t.date.month == _selectedMonth && t.date.year == _selectedYear;
    }).toList();
    _filteredTransactions.sort((a, b) => b.date.compareTo(a.date));
  }

  Map<String, List<TransactionModel>> get groupedTransactions {
    final Map<String, List<TransactionModel>> grouped = {};
    for (var transaction in _filteredTransactions) {
      final String header = _formatDateHeader(transaction.date);
      grouped.putIfAbsent(header, () => []).add(transaction);
    }
    return grouped;
  }

  String _formatDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final transactionDate = DateTime(date.year, date.month, date.day);

    if (transactionDate == today) {
      return 'Hoje';
    } else if (transactionDate == yesterday) {
      return 'Ontem';
    } else {
      return DateFormat('dd \'de\' MMMM', 'pt_BR').format(date);
    }
  }

  Map<int, Map<String, double>> get weeklySummary {
    final Map<int, Map<String, double>> summary = {
      1: {'income': 0.0, 'expense': 0.0},
      2: {'income': 0.0, 'expense': 0.0},
      3: {'income': 0.0, 'expense': 0.0},
      4: {'income': 0.0, 'expense': 0.0},
      5: {'income': 0.0, 'expense': 0.0},
    };

    final firstDayOfMonth = DateTime(_selectedYear, _selectedMonth, 1);
    
    final int firstDayWeekday = firstDayOfMonth.weekday - 1;

    for (var transaction in _filteredTransactions) {
      final int dayOfMonth = transaction.date.day;
      
      int weekNumber = ((dayOfMonth + firstDayWeekday -1 ) / 7).floor();
      
      final int weekKey = (weekNumber + 1).clamp(1, 5);

      if (transaction.type == 'income') {
        summary[weekKey]!['income'] = summary[weekKey]!['income']! + transaction.amount;
      } else {
        summary[weekKey]!['expense'] = summary[weekKey]!['expense']! + transaction.amount;
      }
    }
    return summary;
  }
}
