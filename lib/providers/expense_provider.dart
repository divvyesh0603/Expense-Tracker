import 'package:flutter/material.dart';

import '../models/expense_model.dart';
import '../services/database_service.dart';

class ExpenseProvider extends ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();

  List<Expense> _expenses = [];

  List<Expense> get expenses => _expenses;

  Future<void> loadExpenses() async {
    _expenses = await _databaseService.getExpenses();
    notifyListeners();
  }

  Future<void> addExpense(Expense expense) async {
    await _databaseService.insertExpense(expense);
    await loadExpenses();
  }

  Future<void> updateExpense(Expense expense) async {
    await _databaseService.updateExpense(expense);
    await loadExpenses();
  }

  Future<void> deleteExpense(int id) async {
    await _databaseService.deleteExpense(id);
    await loadExpenses();
  }
}
