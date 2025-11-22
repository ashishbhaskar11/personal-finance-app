import 'package:flutter/material.dart';
import '../models/transaction_model.dart';
import '../services/storage_service.dart';

class TransactionProvider extends ChangeNotifier {
  final StorageService _storageService = StorageService();
  List<TransactionModel> _transactions = [];

  List<TransactionModel> get transactions => _transactions;

  // Filters
  DateTime? _startDate;
  DateTime? _endDate;
  String? _categoryFilter;

  // Getters for filtered transactions
  List<TransactionModel> get filteredTransactions {
    return _transactions.where((tx) {
      bool matchesDate = true;
      if (_startDate != null && _endDate != null) {
        matchesDate = tx.date.isAfter(_startDate!.subtract(const Duration(seconds: 1))) &&
            tx.date.isBefore(_endDate!.add(const Duration(days: 1)));
      }
      bool matchesCategory = _categoryFilter == null || tx.category == _categoryFilter;
      return matchesDate && matchesCategory;
    }).toList();
  }

  double get totalIncome => filteredTransactions
      .where((tx) => tx.type == TransactionType.income)
      .fold(0, (sum, tx) => sum + tx.amount);

  double get totalExpense => filteredTransactions
      .where((tx) => tx.type == TransactionType.expense)
      .fold(0, (sum, tx) => sum + tx.amount);

  double get balance => totalIncome - totalExpense;

  Future<void> loadTransactions() async {
    await _storageService.init();
    _transactions = _storageService.getTransactions();
    // Sort by date descending
    _transactions.sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
  }

  Future<void> addTransaction(TransactionModel transaction) async {
    await _storageService.addTransaction(transaction);
    await loadTransactions();
  }

  Future<void> seedTestData() async {
    final now = DateTime.now();
    final random = DateTime.now().millisecondsSinceEpoch;
    
    final testData = [
      // This Month - Expenses
      TransactionModel(id: 'seed_1_$random', amount: 15.50, category: 'Food', date: now, notes: 'Lunch', type: TransactionType.expense),
      TransactionModel(id: 'seed_2_$random', amount: 45.00, category: 'Transport', date: now.subtract(const Duration(days: 1)), notes: 'Uber', type: TransactionType.expense),
      TransactionModel(id: 'seed_3_$random', amount: 120.00, category: 'Shopping', date: now.subtract(const Duration(days: 2)), notes: 'Groceries', type: TransactionType.expense),
      TransactionModel(id: 'seed_4_$random', amount: 60.00, category: 'Entertainment', date: now.subtract(const Duration(days: 3)), notes: 'Cinema', type: TransactionType.expense),
      TransactionModel(id: 'seed_5_$random', amount: 25.00, category: 'Food', date: now.subtract(const Duration(days: 5)), notes: 'Dinner', type: TransactionType.expense),
      
      // This Month - Income
      TransactionModel(id: 'seed_6_$random', amount: 3500.00, category: 'Salary', date: now.subtract(const Duration(days: 1)), notes: 'Monthly Salary', type: TransactionType.income),
      TransactionModel(id: 'seed_7_$random', amount: 200.00, category: 'Freelance', date: now.subtract(const Duration(days: 4)), notes: 'Small gig', type: TransactionType.income),

      // Last 30 Days - Expenses
      TransactionModel(id: 'seed_8_$random', amount: 80.00, category: 'Bills', date: now.subtract(const Duration(days: 10)), notes: 'Internet', type: TransactionType.expense),
      TransactionModel(id: 'seed_9_$random', amount: 40.00, category: 'Health', date: now.subtract(const Duration(days: 12)), notes: 'Pharmacy', type: TransactionType.expense),
      TransactionModel(id: 'seed_10_$random', amount: 150.00, category: 'Shopping', date: now.subtract(const Duration(days: 15)), notes: 'Clothes', type: TransactionType.expense),
      TransactionModel(id: 'seed_11_$random', amount: 30.00, category: 'Transport', date: now.subtract(const Duration(days: 20)), notes: 'Gas', type: TransactionType.expense),
      
      // Last Month - Expenses
      TransactionModel(id: 'seed_12_$random', amount: 900.00, category: 'Bills', date: now.subtract(const Duration(days: 35)), notes: 'Rent', type: TransactionType.expense),
      TransactionModel(id: 'seed_13_$random', amount: 60.00, category: 'Food', date: now.subtract(const Duration(days: 38)), notes: 'Restaurant', type: TransactionType.expense),
      TransactionModel(id: 'seed_14_$random', amount: 100.00, category: 'Entertainment', date: now.subtract(const Duration(days: 40)), notes: 'Concert', type: TransactionType.expense),
      
      // Last Month - Income
      TransactionModel(id: 'seed_15_$random', amount: 3500.00, category: 'Salary', date: now.subtract(const Duration(days: 32)), notes: 'Last Month Salary', type: TransactionType.income),
      
      // Older
      TransactionModel(id: 'seed_16_$random', amount: 500.00, category: 'Shopping', date: now.subtract(const Duration(days: 65)), notes: 'New Phone', type: TransactionType.expense),
      TransactionModel(id: 'seed_17_$random', amount: 3500.00, category: 'Salary', date: now.subtract(const Duration(days: 62)), notes: 'Salary', type: TransactionType.income),
    ];

    for (var tx in testData) {
      await _storageService.addTransaction(tx);
    }
    await loadTransactions();
  }

  Future<void> deleteTransaction(String id) async {
    await _storageService.deleteTransaction(id);
    await loadTransactions();
  }

  void setDateFilter(DateTime? start, DateTime? end) {
    _startDate = start;
    _endDate = end;
    notifyListeners();
  }

  void setCategoryFilter(String? category) {
    _categoryFilter = category;
    notifyListeners();
  }
  
  // Analytics Helpers
  Map<String, double> getCategoryBreakdown(TransactionType type) {
    final Map<String, double> breakdown = {};
    final relevantTransactions = filteredTransactions.where((tx) => tx.type == type);
    
    for (var tx in relevantTransactions) {
      breakdown[tx.category] = (breakdown[tx.category] ?? 0) + tx.amount;
    }
    return breakdown;
  }
  
  Map<int, double> getMonthlyTotals(TransactionType type) {
    final Map<int, double> totals = {}; // Month index (1-12) -> Total
    
    // Initialize with 0 for last 6 months or current year? 
    // Let's just aggregate available data
    for (var tx in _transactions.where((tx) => tx.type == type)) {
       // This is simple aggregation, might need year consideration for real app
       // For now, let's assume we just show months of current year or similar
       if (tx.date.year == DateTime.now().year) {
         totals[tx.date.month] = (totals[tx.date.month] ?? 0) + tx.amount;
       }
    }
    return totals;
  }
}
