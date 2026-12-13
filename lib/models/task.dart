import '../core/dates.dart';

/// `daily`: tarefa de um dia do calendário. `main`: meta sem data.
enum TaskType { daily, main }

class Task {
  final int? id;
  final String title;
  final String notes;
  final bool important;
  final bool done;
  final DateTime? date;
  final TaskType type;
  final int position;
  final DateTime? createdAt;
  final DateTime? completedAt;

  const Task({
    this.id,
    required this.title,
    this.notes = '',
    this.important = false,
    this.done = false,
    this.date,
    this.type = TaskType.daily,
    this.position = 0,
    this.createdAt,
    this.completedAt,
  });

  Task copyWith({
    int? id,
    String? title,
    String? notes,
    bool? important,
    bool? done,
    DateTime? date,
    TaskType? type,
    int? position,
    DateTime? createdAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      important: important ?? this.important,
      done: done ?? this.done,
      date: date ?? this.date,
      type: type ?? this.type,
      position: position ?? this.position,
      createdAt: createdAt ?? this.createdAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }

  /// Marca/desmarca como concluída e registra quando foi concluída.
  Task toggleDone([DateTime? now]) => done
      ? copyWith(done: false, clearCompletedAt: true)
      : copyWith(done: true, completedAt: now ?? DateTime.now());

  Map<String, Object?> toMap(int userId) {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'title': title,
      'notes': notes,
      'important': important ? 1 : 0,
      'done': done ? 1 : 0,
      'date': date == null ? null : dateKey(date!),
      'type': type.name,
      'position': position,
      'created_at': createdAt?.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
    };
  }

  factory Task.fromMap(Map<String, Object?> map) {
    final rawDate = map['date'] as String?;
    return Task(
      id: map['id'] as int?,
      title: (map['title'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      important: ((map['important'] as int?) ?? 0) == 1,
      done: ((map['done'] as int?) ?? 0) == 1,
      date: rawDate == null || rawDate.isEmpty ? null : parseDateKey(rawDate.substring(0, 10)),
      type: map['type'] == 'main' ? TaskType.main : TaskType.daily,
      position: (map['position'] as int?) ?? 0,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? ''),
      completedAt: DateTime.tryParse((map['completed_at'] as String?) ?? ''),
    );
  }

  /// Ordem da lista: pendentes primeiro, importantes no topo, depois ordem de criação.
  static int compareForList(Task a, Task b) {
    if (a.done != b.done) return a.done ? 1 : -1;
    if (a.important != b.important) return a.important ? -1 : 1;
    final p = a.position.compareTo(b.position);
    if (p != 0) return p;
    return (a.id ?? 0).compareTo(b.id ?? 0);
  }
}

/// Quantas tarefas um dia tem e quantas foram concluídas (marcadores do calendário).
class DayCount {
  final int total;
  final int done;
  const DayCount(this.total, this.done);
}
