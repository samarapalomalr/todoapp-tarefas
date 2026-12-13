import 'package:flutter_test/flutter_test.dart';
import 'package:todo_app_flutter/models/task.dart';
import 'package:todo_app_flutter/services/stats_service.dart';

void main() {
  final now = DateTime(2026, 12, 13, 15); // domingo
  DateTime day(int offset) => DateTime(2026, 12, 13).subtract(Duration(days: offset));

  test('sequência conta dias seguidos com pelo menos uma tarefa concluída', () {
    final tasks = [
      Task(title: 'a', done: true, date: day(0)),
      Task(title: 'b', done: true, date: day(1)),
      Task(title: 'c', done: true, date: day(2)),
      Task(title: 'd', done: false, date: day(3)), // quebra aqui
      Task(title: 'e', done: true, date: day(4)),
    ];
    expect(StatsService.compute(tasks, now: now).streak, 3);
  });

  test('sequência não quebra se hoje ainda não tem nada concluído', () {
    final tasks = [
      Task(title: 'hoje', done: false, date: day(0)),
      Task(title: 'ontem', done: true, date: day(1)),
      Task(title: 'anteontem', done: true, date: day(2)),
    ];
    expect(StatsService.compute(tasks, now: now).streak, 2);
  });

  test('últimos 7 dias e taxa de conclusão', () {
    final tasks = [
      Task(title: 'a', done: true, date: day(0)),
      Task(title: 'b', done: false, date: day(0)),
      Task(title: 'c', done: true, date: day(6)),
      Task(title: 'futuro', done: false, date: DateTime(2026, 12, 20)),
    ];
    final s = StatsService.compute(tasks, now: now);
    expect(s.last7Days.length, 7);
    expect(s.last7Days.last.total, 2);
    expect(s.last7Days.last.done, 1);
    expect(s.last7Days.first.done, 1);
    expect(s.totalTasks, 3); // a tarefa do futuro não conta
    expect(s.completionRate, closeTo(2 / 3, 1e-9));
  });

  test('melhor dia da semana exige pelo menos 3 tarefas', () {
    final sexta = DateTime(2026, 12, 11);
    final tasks = [
      for (var i = 0; i < 3; i++) Task(title: 's$i', done: true, date: sexta),
      Task(title: 'x', done: false, date: day(0)),
    ];
    final s = StatsService.compute(tasks, now: now);
    expect(s.bestWeekday, 4); // sexta
    expect(s.bestWeekdayRate, 1.0);
  });
}
