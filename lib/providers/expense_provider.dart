import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/expense_model.dart';
import '../services/database_service.dart';
import '../services/firestore_service.dart';

class ExpenseProvider extends ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  final FirestoreService _firestoreService = FirestoreService();

  List<Expense> _expenses = [];

  List<Expense> get expenses => _expenses;

  String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  bool _isSyncing = false;

  // Load local expenses and synchronize with Firestore.
  Future<void> loadExpenses() async {
    _expenses = await _databaseService.getExpenses();
    notifyListeners();

    await syncExpenses();
  }

  // Synchronize pending changes with Firestore.
  Future<void> syncExpenses() async {
    final userId = _userId;

    if (userId == null || _isSyncing) return;

    _isSyncing = true;

    try {
      // 1. Upload new expenses and retry pending updates.
      final pendingExpenses = await _databaseService.getPendingExpenses();

      for (final expense in pendingExpenses) {
        if (expense.cloudId == null) {
          final cloudId = await _firestoreService.addExpense(userId, expense);

          await _databaseService.markExpenseSynced(expense.id!, cloudId);
        } else {
          await _firestoreService.updateExpense(userId, expense);

          await _databaseService.markExpenseSynced(
            expense.id!,
            expense.cloudId!,
          );
        }
      }

      // 2. Retry pending deletions.
      final pendingDeletions = await _databaseService.getPendingDeletions();

      for (final expense in pendingDeletions) {
        await _firestoreService.deleteExpense(userId, expense.cloudId!);

        await _databaseService.permanentlyDeleteExpense(expense.id!);
      }

      // 3. Fetch cloud expenses.
      final cloudExpenses = await _firestoreService.getExpenses(userId);

      final localExpenses = await _databaseService.getExpenses();

      for (final cloudExpense in cloudExpenses) {
        final localExpense = localExpenses
            .where((expense) => expense.cloudId == cloudExpense.cloudId)
            .firstOrNull;

        if (localExpense == null) {
          await _databaseService.insertExpense(cloudExpense);
        }
      }

      // 4. Refresh displayed expenses.
      _expenses = await _databaseService.getExpenses();
      notifyListeners();
    } catch (e) {
      debugPrint('Firestore sync error: $e');
    } finally {
      _isSyncing = false;
    }
  }

  // Add expense.
  Future<void> addExpense(Expense expense) async {
    await _databaseService.insertExpense(expense);
    await loadExpenses();
  }

  // Update expense.
  Future<void> updateExpense(Expense expense) async {
    await _databaseService.updateExpense(expense);
    await loadExpenses();
  }

  // Delete expense.
  Future<void> deleteExpense(int id) async {
    await _databaseService.markExpenseDeleted(id);
    await loadExpenses();
  }
}
