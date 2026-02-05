class Task {
  final int? id;
  final String title;
  final bool important;
  final bool done;
  final DateTime? date;
  final String type; // 'daily' ou 'main'

  Task({
    this.id,
    required this.title,
    required this.important,
    required this.done,
    this.date,
    this.type = 'daily',
  });

  Task copyWith({
    int? id,
    String? title,
    bool? important,
    bool? done,
    DateTime? date,
    String? type,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      important: important ?? this.important,
      done: done ?? this.done,
      date: date ?? this.date,
      type: type ?? this.type,
    );
  }

  Map<String, dynamic> toMap(int userId) {
    return {
      'user_id': userId,
      'title': title,
      'important': important ? 1 : 0,
      'done': done ? 1 : 0,
      'date': date != null ? date!.toIso8601String().substring(0, 10) : null,
      'type': type,
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'],
      title: map['title'],
      important: map['important'] == 1,
      done: map['done'] == 1,
      date: map['date'] != null ? DateTime.parse(map['date']) : null,
      type: map['type'],
    );
  }
}
