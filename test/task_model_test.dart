import 'package:flutter_test/flutter_test.dart';
import 'package:todo_app_flutter/models/task.dart';

void main() {
  test('toMap e fromMap preservam os dados', () {
    final t = Task(
      id: 7,
      title: 'Estudar Flutter',
      notes: 'capítulo 3',
      important: true,
      done: true,
      date: DateTime(2026, 12, 13),
      completedAt: DateTime(2026, 12, 13, 18, 30),
    );
    final back = Task.fromMap(t.toMap(1));
    expect(back.id, 7);
    expect(back.title, 'Estudar Flutter');
    expect(back.notes, 'capítulo 3');
    expect(back.important, isTrue);
    expect(back.done, isTrue);
    expect(back.date, DateTime(2026, 12, 13));
    expect(back.type, TaskType.daily);
    expect(back.completedAt, DateTime(2026, 12, 13, 18, 30));
  });

  test('data é salva como yyyy-MM-dd', () {
    final map = Task(title: 'x', date: DateTime(2026, 1, 5)).toMap(1);
    expect(map['date'], '2026-01-05');
  });

  test('toggleDone registra e limpa a data de conclusão', () {
    final t = const Task(title: 'x');
    final done = t.toggleDone(DateTime(2026, 12, 13, 10));
    expect(done.done, isTrue);
    expect(done.completedAt, DateTime(2026, 12, 13, 10));
    final undone = done.toggleDone();
    expect(undone.done, isFalse);
    expect(undone.completedAt, isNull);
  });

  test('ordem da lista: pendentes primeiro, importantes no topo', () {
    final tasks = [
      const Task(id: 1, title: 'feita', done: true, position: 1),
      const Task(id: 2, title: 'normal', position: 2),
      const Task(id: 3, title: 'importante', important: true, position: 3),
    ]..sort(Task.compareForList);
    expect(tasks.map((t) => t.title), ['importante', 'normal', 'feita']);
  });
}
