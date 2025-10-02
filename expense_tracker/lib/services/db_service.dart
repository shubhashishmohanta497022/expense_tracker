import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:path_provider/path_provider.dart';

class DbService {
  static final DbService instance = DbService._init();
  static Database? _database;

  DbService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('expenses.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getApplicationDocumentsDirectory();
    final path = join(dbPath.path, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT';
    const intType = 'INTEGER NOT NULL';
    const realType = 'REAL NOT NULL';

    await db.execute('''
      CREATE TABLE expenses (
        id $idType,
        user_id $intType,
        amount $realType,
        description $textType,
        type $textType NOT NULL,
        date $textType NOT NULL,
        last_updated $intType
      )
    ''');
  }

  // Create
  Future<void> insertExpense(Expense expense) async {
    final db = await instance.database;
    await db.insert('expenses', expense.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Read
  Future<Expense?> getExpenseById(String id) async {
    final db = await instance.database;
    final maps = await db.query(
      'expenses',
      columns: ['id', 'user_id', 'amount', 'description', 'type', 'date', 'last_updated'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Expense.fromMap(maps.first);
    } else {
      return null;
    }
  }

  // Read All
  Future<List<Expense>> getAllExpenses() async {
    final db = await instance.database;
    final result = await db.query('expenses', orderBy: 'date DESC');
    return result.map((json) => Expense.fromMap(json)).toList();
  }

  // Read All for a user
  Future<List<Expense>> getExpensesForUser(int userId) async {
    final db = await instance.database;
    final result = await db.query(
      'expenses',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'date DESC',
    );
    return result.map((json) => Expense.fromMap(json)).toList();
  }

  // Update
  Future<int> updateExpense(Expense expense) async {
    final db = await instance.database;
    return db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  // Delete
  Future<int> deleteExpense(String id) async {
    final db = await instance.database;
    return await db.delete(
      'expenses',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Merge expenses from sync
  Future<void> mergeExpenses(List<Expense> remoteExpenses) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      for (final remoteExpense in remoteExpenses) {
        final localResult = await txn.query('expenses', where: 'id = ?', whereArgs: [remoteExpense.id]);
        if (localResult.isEmpty) {
          await txn.insert('expenses', remoteExpense.toMap());
        } else {
          final localExpense = Expense.fromMap(localResult.first);
          if (remoteExpense.lastUpdated > localExpense.lastUpdated) {
            await txn.update('expenses', remoteExpense.toMap(), where: 'id = ?', whereArgs: [remoteExpense.id]);
          }
        }
      }
    });
  }

  // Clear database for restore
  Future<void> clearDatabase() async {
    final db = await instance.database;
    await db.delete('expenses');
  }


  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
