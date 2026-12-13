import 'package:flutter_test/flutter_test.dart';
import 'package:todo_app_flutter/models/task.dart';
import 'package:todo_app_flutter/services/completion_predictor.dart';

List<Task> _history() {
  final start = DateTime(2026, 11, 1);
  final tasks = <Task>[];
  for (var i = 0; i < 20; i++) {
    final d = start.add(Duration(days: i));
    tasks.add(Task(title: 'Academia de manhã', done: true, date: d));
    tasks.add(Task(title: 'Organizar planilha financeira', done: false, date: d));
  }
  return tasks;
}

void main() {
  test('tokenize ignora acentos, maiúsculas e palavras curtas', () {
    expect(CompletionPredictor.tokenize('Estudar Matemática para a PROVA'), ['estudar', 'matematica', 'prova']);
  });

  test('sem histórico suficiente, não faz previsão', () {
    final p = CompletionPredictor()..train([Task(title: 'a', date: DateTime(2026, 1, 1))]);
    expect(p.isReady, isFalse);
    expect(p.probability('qualquer coisa'), isNull);
  });

  test('aprende quais tarefas costumam ser concluídas', () {
    final p = CompletionPredictor()..train(_history());
    final gym = p.probability('Academia', date: DateTime(2026, 12, 1))!;
    final sheet = p.probability('Planilha do mês', date: DateTime(2026, 12, 1))!;
    expect(gym, greaterThan(0.8));
    expect(sheet, lessThan(0.2));
  });

  test('palavras mais fortes de cada lado', () {
    final p = CompletionPredictor()..train(_history());
    expect(p.strongestWords(done: true), contains('academia'));
    expect(p.strongestWords(done: false), contains('planilha'));
  });

  test('acurácia no holdout cronológico', () {
    expect(CompletionPredictor.holdoutAccuracy(_history()), 1.0);
  });
}
