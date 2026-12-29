import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/expense_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get expenses collection for the logged-in user.
  CollectionReference<Map<String, dynamic>> _expensesCollection(String userId) {
    return _firestore.collection('users').doc(userId).collection('expenses');
  }

  // Add expense to Firestore.
  Future<String> addExpense(String userId, Expense expense) async {
    final document = await _expensesCollection(
      userId,
    ).add(expense.toCloudMap());

    return document.id;
  }

  // Fetch all expenses from Firestore.
  Future<List<Expense>> getExpenses(String userId) async {
    final snapshot = await _expensesCollection(
      userId,
    ).orderBy('date', descending: true).get();

    return snapshot.docs.map((doc) {
      return Expense.fromCloudMap(doc.id, doc.data());
    }).toList();
  }

  // Update an existing Firestore expense.
  Future<void> updateExpense(String userId, Expense expense) async {
    if (expense.cloudId == null) {
      throw Exception('Expense does not have a cloud ID.');
    }

    await _expensesCollection(
      userId,
    ).doc(expense.cloudId).update(expense.toCloudMap());
  }

  // Delete an expense from Firestore.
  Future<void> deleteExpense(String userId, String cloudId) async {
    await _expensesCollection(userId).doc(cloudId).delete();
  }
}
