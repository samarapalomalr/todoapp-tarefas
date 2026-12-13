import 'dart:math';

import '../models/task.dart';

/// IA que estima a chance de você concluir uma tarefa.
///
/// É um classificador Naive Bayes treinado no próprio aparelho com o seu
/// histórico (tarefas de dias anteriores, concluídas ou não). Ele usa:
/// - as palavras do título ("academia", "relatório", "estudar"...);
/// - se a tarefa foi marcada como importante;
/// - o dia da semana.
///
/// Tudo roda offline e nenhum dado sai do celular.
class CompletionPredictor {
  static const minSamples = 8;

  int _n = 0;
  int _nDone = 0;
  final Map<String, int> _tokDone = {};
  final Map<String, int> _tokPending = {};
  int _impDone = 0;
  int _impPending = 0;
  final List<int> _wdDone = List.filled(7, 0);
  final List<int> _wdPending = List.filled(7, 0);

  int get samples => _n;
  bool get isReady => _n >= minSamples;

  static const _stopwords = {
    'de', 'da', 'do', 'das', 'dos', 'para', 'pra', 'com', 'uma', 'um', 'que', 'por',
    'na', 'no', 'nas', 'nos', 'em', 'ao', 'aos', 'as', 'os', 'meu', 'minha', 'sobre',
    'the', 'and', 'for', 'to', 'of',
  };

  static const _accents = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
    'é': 'e', 'ê': 'e', 'è': 'e', 'í': 'i', 'î': 'i',
    'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ú': 'u', 'ü': 'u', 'ç': 'c',
  };

  static List<String> tokenize(String text) {
    final lower = text.toLowerCase().split('').map((c) => _accents[c] ?? c).join();
    return lower
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length >= 3 && !_stopwords.contains(t))
        .toSet()
        .toList();
  }

  /// Treina com tarefas que já tiveram um desfecho (dias anteriores a hoje).
  void train(Iterable<Task> history) {
    _n = 0;
    _nDone = 0;
    _tokDone.clear();
    _tokPending.clear();
    _impDone = 0;
    _impPending = 0;
    _wdDone.fillRange(0, 7, 0);
    _wdPending.fillRange(0, 7, 0);

    for (final t in history) {
      _n++;
      final tokens = tokenize(t.title);
      final wd = t.date == null ? null : t.date!.weekday - 1;
      if (t.done) {
        _nDone++;
        for (final tok in tokens) {
          _tokDone[tok] = (_tokDone[tok] ?? 0) + 1;
        }
        if (t.important) _impDone++;
        if (wd != null) _wdDone[wd]++;
      } else {
        for (final tok in tokens) {
          _tokPending[tok] = (_tokPending[tok] ?? 0) + 1;
        }
        if (t.important) _impPending++;
        if (wd != null) _wdPending[wd]++;
      }
    }
  }

  /// Probabilidade (0–1) de concluir, ou `null` se ainda não há histórico suficiente.
  double? probability(String title, {bool important = false, DateTime? date}) {
    if (!isReady) return null;
    final nPending = _n - _nDone;

    // log-odds começa pela taxa geral de conclusão (com suavização de Laplace)
    var logOdds = log((_nDone + 1) / (nPending + 1));

    for (final tok in tokenize(title)) {
      final cd = _tokDone[tok] ?? 0;
      final cp = _tokPending[tok] ?? 0;
      if (cd + cp == 0) continue; // palavra nunca vista não muda nada
      logOdds += log(((cd + 1) / (_nDone + 2)) / ((cp + 1) / (nPending + 2)));
    }

    final impD = important ? _impDone : _nDone - _impDone;
    final impP = important ? _impPending : nPending - _impPending;
    logOdds += log(((impD + 1) / (_nDone + 2)) / ((impP + 1) / (nPending + 2)));

    if (date != null) {
      final wd = date.weekday - 1;
      logOdds += log(((_wdDone[wd] + 1) / (_nDone + 7)) / ((_wdPending[wd] + 1) / (nPending + 7)));
    }

    return 1 / (1 + exp(-logOdds));
  }

  /// Palavras que mais aparecem em tarefas concluídas (ou pendentes, se [done] = false).
  List<String> strongestWords({bool done = true, int limit = 3, int minCount = 2}) {
    final nPending = _n - _nDone;
    final scores = <String, double>{};
    for (final tok in {..._tokDone.keys, ..._tokPending.keys}) {
      final cd = _tokDone[tok] ?? 0;
      final cp = _tokPending[tok] ?? 0;
      if (cd + cp < minCount) continue;
      final ratio = log(((cd + 1) / (_nDone + 2)) / ((cp + 1) / (nPending + 2)));
      if (done ? ratio > 0.3 : ratio < -0.3) scores[tok] = ratio;
    }
    final ordered = scores.keys.toList()
      ..sort((a, b) => done ? scores[b]!.compareTo(scores[a]!) : scores[a]!.compareTo(scores[b]!));
    return ordered.take(limit).toList();
  }

  /// Acurácia "honesta": treina com os 80% mais antigos e testa nos 20% mais recentes.
  /// Retorna `null` se não houver dados suficientes.
  static double? holdoutAccuracy(List<Task> history) {
    final sorted = history.where((t) => t.date != null).toList()
      ..sort((a, b) => a.date!.compareTo(b.date!));
    final cut = (sorted.length * 0.8).floor();
    if (cut < minSamples || sorted.length - cut < 3) return null;

    final model = CompletionPredictor()..train(sorted.take(cut));
    var correct = 0;
    final test = sorted.skip(cut).toList();
    for (final t in test) {
      final p = model.probability(t.title, important: t.important, date: t.date)!;
      if ((p >= 0.5) == t.done) correct++;
    }
    return correct / test.length;
  }
}
