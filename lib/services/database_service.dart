import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/expense_model.dart';

class DatabaseService {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'expenses.db');

    return await openDatabase(
      path,
      version: 3,

      // Create database for new installations.
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            cloudId TEXT,
            title TEXT NOT NULL,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            type TEXT NOT NULL,
            date TEXT NOT NULL,
            syncStatus TEXT NOT NULL DEFAULT 'synced',
            isDeleted INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },

      // Upgrade existing databases.
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE expenses ADD COLUMN cloudId TEXT');
        }

        if (oldVersion < 3) {
          await db.execute('''
            ALTER TABLE expenses
            ADD COLUMN syncStatus TEXT NOT NULL DEFAULT 'synced'
          ''');

          await db.execute('''
            ALTER TABLE expenses
            ADD COLUMN isDeleted INTEGER NOT NULL DEFAULT 0
          ''');
        }
      },
    );
  }

  // Add expense.
  Future<int> insertExpense(Expense expense) async {
    final db = await database;

    return await db.insert('expenses', {
      ...expense.toMap(),
      'syncStatus': 'pending',
      'isDeleted': 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Fetch visible expenses.
  Future<List<Expense>> getExpenses() async {
    final db = await database;

    final maps = await db.query(
      'expenses',
      where: 'isDeleted = ?',
      whereArgs: [0],
      orderBy: 'date DESC',
    );

    return maps.map((map) => Expense.fromMap(map)).toList();
  }

  // Fetch expenses waiting to be uploaded or updated.
  Future<List<Expense>> getPendingExpenses() async {
    final db = await database;

    final maps = await db.query(
      'expenses',
      where: 'syncStatus = ? AND isDeleted = ?',
      whereArgs: ['pending', 0],
    );

    return maps.map((map) => Expense.fromMap(map)).toList();
  }

  // Fetch expenses waiting for cloud deletion.
  Future<List<Expense>> getPendingDeletions() async {
    final db = await database;

    final maps = await db.query(
      'expenses',
      where: 'isDeleted = ? AND cloudId IS NOT NULL',
      whereArgs: [1],
    );

    return maps.map((map) => Expense.fromMap(map)).toList();
  }

  // Update expense and mark it as pending.
  Future<int> updateExpense(Expense expense) async {
    final db = await database;

    return await db.update(
      'expenses',
      {...expense.toMap(), 'syncStatus': 'pending'},
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  // Save Firestore ID and mark expense as synced.
  Future<int> markExpenseSynced(int id, String cloudId) async {
    final db = await database;

    return await db.update(
      'expenses',
      {'cloudId': cloudId, 'syncStatus': 'synced'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Mark expense for cloud deletion.
  Future<void> markExpenseDeleted(int id) async {
    final db = await database;

    final results = await db.query(
      'expenses',
      columns: ['cloudId'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (results.isEmpty) return;

    final cloudId = results.first['cloudId'];

    if (cloudId == null) {
      // It was never uploaded, so there is nothing to delete online.
      await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
    } else {
      // Keep it locally until Firestore deletion succeeds.
      await db.update(
        'expenses',
        {'isDeleted': 1, 'syncStatus': 'pending'},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  // Permanently remove after cloud deletion succeeds.
  Future<int> permanentlyDeleteExpense(int id) async {
    final db = await database;

    return await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }
}
