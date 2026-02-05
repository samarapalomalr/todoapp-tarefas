import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/task.dart';
import '../models/task_history.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _db;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), 'todoapp.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT NOT NULL,
            password TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE tasks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER,
            title TEXT,
            important INTEGER,
            done INTEGER,
            date TEXT,
            type TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE main_tasks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER,
            title TEXT,
            important INTEGER,
            done INTEGER,
            type TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE task_history (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER,
            title TEXT,
            category TEXT,
            priority INTEGER,
            completed INTEGER
          )
        ''');
      },
    );
  }

  // ======================
  // USUÁRIOS (LOGIN)
  // ======================
  Future<int?> validateUser(String username, String password) async {
    final db = await database;

    final result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
    );

    if (result.isEmpty) return null;
    return result.first['id'] as int;
  }

  Future<bool> registerUser(String username, String password) async {
    final db = await database;

    final exists = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username],
    );

    if (exists.isNotEmpty) return false;

    await db.insert('users', {
      'username': username,
      'password': password,
    });

    return true;
  }

  // ======================
  // TAREFAS DIÁRIAS
  // ======================
  Future<List<Task>> loadTasks(int userId, DateTime date) async {
    final db = await database;
    final d = date.toIso8601String().substring(0, 10);

    final result = await db.query(
      'tasks',
      where: 'user_id = ? AND date = ?',
      whereArgs: [userId, d],
    );

    return result.map((e) => Task.fromMap(e)).toList();
  }

  Future<void> saveTasks(
    int userId,
    DateTime date,
    List<Task> tasks,
  ) async {
    final db = await database;
    final d = date.toIso8601String().substring(0, 10);

    await db.delete(
      'tasks',
      where: 'user_id = ? AND date = ?',
      whereArgs: [userId, d],
    );

    for (final t in tasks) {
      await db.insert('tasks', {
        'user_id': userId,
        'title': t.title,
        'important': t.important ? 1 : 0,
        'done': t.done ? 1 : 0,
        'date': d,
        'type': 'daily',
      });
    }
  }

  // ======================
  // TAREFAS PRINCIPAIS
  // ======================
  Future<List<Task>> loadMainTasks(int userId) async {
    final db = await database;

    final result = await db.query(
      'main_tasks',
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    return result.map((e) => Task.fromMap(e)).toList();
  }

  Future<void> saveMainTasks(int userId, List<Task> tasks) async {
    final db = await database;

    await db.delete(
      'main_tasks',
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    for (final t in tasks) {
      await db.insert('main_tasks', {
        'user_id': userId,
        'title': t.title,
        'important': t.important ? 1 : 0,
        'done': t.done ? 1 : 0,
        'type': 'main',
      });
    }
  }

  // ======================
  // DAILY REVIEW
  // ======================
  Future<List<Task>> loadTasksForReview(int userId, DateTime date) async {
    return loadTasks(userId, date);
  }

  Future<void> saveDailyReview(
    int userId,
    DateTime date,
    List<Task> tasks,
  ) async {
    for (final t in tasks) {
      await saveTaskHistory(
        userId,
        t.title,
        'daily',
        t.important ? 2 : 1,
        t.done ? 1 : 0,
      );
    }
  }

  // ======================
  // HISTÓRICO
  // ======================
  Future<void> saveTaskHistory(
    int userId,
    String title,
    String category,
    int priority,
    int completed,
  ) async {
    final db = await database;

    await db.insert('task_history', {
      'user_id': userId,
      'title': title,
      'category': category,
      'priority': priority,
      'completed': completed,
    });
  }

  Future<List<TaskHistory>> loadTaskHistory(int userId) async {
    final db = await database;

    final result = await db.query(
      'task_history',
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    return result.map((e) => TaskHistory.fromMap(e)).toList();
  }
}
