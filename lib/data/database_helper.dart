import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../core/dates.dart';
import '../core/password.dart';
import '../models/task.dart';

/// Acesso ao SQLite.
///
/// Versão 2 do banco:
/// - senhas com hash + salt (antes eram texto puro);
/// - tarefas diárias e metas na mesma tabela `tasks` (coluna `type`);
/// - cada tarefa é inserida/atualizada/apagada pelo `id`
///   (antes a lista inteira do dia era apagada e regravada a cada clique);
/// - tabela `daily_reviews` para a revisão do dia não se repetir.
///
/// Quem já usava a versão 1 tem os dados migrados automaticamente.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _dbName = 'todoapp.db';
  static const _version = 2;

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: _version,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async => _createSchema(db),
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) await _migrateToV2(db);
      },
    );
  }

  // ---------------------------------------------------------------- schema
  static Future<void> _createUsers(DatabaseExecutor db) => db.execute('''
    CREATE TABLE users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      username TEXT NOT NULL UNIQUE COLLATE NOCASE,
      password_hash TEXT NOT NULL,
      salt TEXT NOT NULL,
      created_at TEXT
    )''');

  static Future<void> _createTasks(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        important INTEGER NOT NULL DEFAULT 0,
        done INTEGER NOT NULL DEFAULT 0,
        date TEXT,
        type TEXT NOT NULL DEFAULT 'daily',
        position INTEGER NOT NULL DEFAULT 0,
        created_at TEXT,
        completed_at TEXT
      )''');
    await db.execute('CREATE INDEX idx_tasks_user_type_date ON tasks(user_id, type, date)');
  }

  static Future<void> _createReviews(DatabaseExecutor db) => db.execute('''
    CREATE TABLE daily_reviews (
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      date TEXT NOT NULL,
      total INTEGER NOT NULL,
      done INTEGER NOT NULL,
      reviewed_at TEXT,
      PRIMARY KEY (user_id, date)
    )''');

  static Future<void> _createSchema(DatabaseExecutor db) async {
    await _createUsers(db);
    await _createTasks(db);
    await _createReviews(db);
  }

  /// v1 → v2: gera hash das senhas antigas e junta `tasks` + `main_tasks`.
  static Future<void> _migrateToV2(DatabaseExecutor db) async {
    // usuários
    final oldUsers = await db.query('users');
    await db.execute('ALTER TABLE users RENAME TO users_v1');
    await _createUsers(db);
    for (final u in oldUsers) {
      final salt = PasswordHasher.newSalt();
      await db.insert(
        'users',
        {
          'id': u['id'],
          'username': u['username'],
          'password_hash': PasswordHasher.hash((u['password'] as String?) ?? '', salt),
          'salt': salt,
          'created_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    // tarefas diárias + metas na mesma tabela
    await db.execute('ALTER TABLE tasks RENAME TO tasks_v1');
    await _createTasks(db);
    await db.execute('''
      INSERT INTO tasks (id, user_id, title, important, done, date, type, position)
      SELECT id, user_id, COALESCE(title, ''), COALESCE(important, 0), COALESCE(done, 0),
             date, 'daily', id
      FROM tasks_v1
      WHERE user_id IN (SELECT id FROM users)''');
    await db.execute('''
      INSERT INTO tasks (user_id, title, important, done, date, type, position)
      SELECT user_id, COALESCE(title, ''), COALESCE(important, 0), COALESCE(done, 0),
             NULL, 'main', id
      FROM main_tasks
      WHERE user_id IN (SELECT id FROM users)''');

    await db.execute('DROP TABLE tasks_v1');
    await db.execute('DROP TABLE IF EXISTS main_tasks');
    await db.execute('DROP TABLE IF EXISTS task_history');
    await db.execute('DROP TABLE users_v1');
    await _createReviews(db);
  }

  // ---------------------------------------------------------------- usuários
  Future<Map<String, Object?>?> findUser(String username) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'username = ? COLLATE NOCASE',
      whereArgs: [username],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Retorna o id do novo usuário, ou `null` se o nome já existir.
  Future<int?> createUser(String username, String passwordHash, String salt) async {
    if (await findUser(username) != null) return null;
    final db = await database;
    return db.insert('users', {
      'username': username,
      'password_hash': passwordHash,
      'salt': salt,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<bool> userExists(int id) async {
    final db = await database;
    final rows = await db.query('users', columns: ['id'], where: 'id = ?', whereArgs: [id]);
    return rows.isNotEmpty;
  }

  // ---------------------------------------------------------------- tarefas
  Future<List<Task>> tasksForDay(int userId, DateTime day) async {
    final db = await database;
    final rows = await db.query(
      'tasks',
      where: "user_id = ? AND type = 'daily' AND date = ?",
      whereArgs: [userId, dateKey(day)],
    );
    return rows.map(Task.fromMap).toList()..sort(Task.compareForList);
  }

  Future<List<Task>> mainTasks(int userId) async {
    final db = await database;
    final rows = await db.query('tasks', where: "user_id = ? AND type = 'main'", whereArgs: [userId]);
    return rows.map(Task.fromMap).toList()..sort(Task.compareForList);
  }

  /// Todas as tarefas diárias (para estatísticas e para treinar a IA).
  Future<List<Task>> allDailyTasks(int userId) async {
    final db = await database;
    final rows = await db.query(
      'tasks',
      where: "user_id = ? AND type = 'daily' AND date IS NOT NULL",
      whereArgs: [userId],
      orderBy: 'date ASC, id ASC',
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<Task> insertTask(int userId, Task task) async {
    final db = await database;
    final maxRow = await db.rawQuery(
      'SELECT COALESCE(MAX(position), 0) AS m FROM tasks WHERE user_id = ?',
      [userId],
    );
    final position = ((maxRow.first['m'] as int?) ?? 0) + 1;
    final toSave = task.copyWith(position: position, createdAt: task.createdAt ?? DateTime.now());
    final map = toSave.toMap(userId)..remove('id');
    final id = await db.insert('tasks', map);
    return toSave.copyWith(id: id);
  }

  Future<void> updateTask(int userId, Task task) async {
    final db = await database;
    await db.update(
      'tasks',
      task.toMap(userId)..remove('id'),
      where: 'id = ? AND user_id = ?',
      whereArgs: [task.id, userId],
    );
  }

  Future<void> deleteTask(int userId, int id) async {
    final db = await database;
    await db.delete('tasks', where: 'id = ? AND user_id = ?', whereArgs: [id, userId]);
  }

  /// Total e concluídas por dia, para os marcadores do calendário.
  Future<Map<String, DayCount>> dayCounts(int userId, DateTime from, DateTime to) async {
    final db = await database;
    final rows = await db.rawQuery(
      "SELECT date, COUNT(*) AS total, COALESCE(SUM(done), 0) AS done FROM tasks "
      "WHERE user_id = ? AND type = 'daily' AND date BETWEEN ? AND ? GROUP BY date",
      [userId, dateKey(from), dateKey(to)],
    );
    return {
      for (final r in rows)
        r['date'] as String: DayCount((r['total'] as int?) ?? 0, (r['done'] as int?) ?? 0),
    };
  }

  /// Move as tarefas pendentes de um dia para outro. Retorna quantas foram movidas.
  Future<int> movePendingTasks(int userId, DateTime from, DateTime to) async {
    final db = await database;
    return db.update(
      'tasks',
      {'date': dateKey(to)},
      where: "user_id = ? AND type = 'daily' AND done = 0 AND date = ?",
      whereArgs: [userId, dateKey(from)],
    );
  }

  // ---------------------------------------------------------------- revisão do dia
  Future<bool> isReviewed(int userId, DateTime day) async {
    final db = await database;
    final rows = await db.query(
      'daily_reviews',
      where: 'user_id = ? AND date = ?',
      whereArgs: [userId, dateKey(day)],
    );
    return rows.isNotEmpty;
  }

  Future<void> saveReview(int userId, DateTime day, int total, int done) async {
    final db = await database;
    await db.insert(
      'daily_reviews',
      {
        'user_id': userId,
        'date': dateKey(day),
        'total': total,
        'done': done,
        'reviewed_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
