import '../core/dates.dart';
import '../models/task.dart';

class DayStat {
  final DateTime day;
  final int total;
  final int done;
  const DayStat(this.day, this.total, this.done);
  double get rate => total == 0 ? 0 : done / total;
}

class StatsSummary {
  final int totalTasks;
  final int totalDone;
  final int streak;
  final List<DayStat> last7Days;
  final int? bestWeekday; // 0 = segunda ... 6 = domingo
  final double? bestWeekdayRate;

  const StatsSummary({
    required this.totalTasks,
    required this.totalDone,
    required this.streak,
    required this.last7Days,
    this.bestWeekday,
    this.bestWeekdayRate,
  });

  double get completionRate => totalTasks == 0 ? 0 : totalDone / totalTasks;
}

/// Estatísticas calculadas a partir das tarefas diárias (Dart puro, testável).
class StatsService {
  static StatsSummary compute(List<Task> daily, {DateTime? now}) {
    final todayDate = dateOnly(now ?? DateTime.now());
    final byDay = <String, List<int>>{}; // key -> [total, done]
    for (final t in daily) {
      if (t.date == null) continue;
      final k = dateKey(t.date!);
      final v = byDay.putIfAbsent(k, () => [0, 0]);
      v[0]++;
      if (t.done) v[1]++;
    }

    DayStat stat(DateTime d) {
      final v = byDay[dateKey(d)];
      return DayStat(d, v?[0] ?? 0, v?[1] ?? 0);
    }

    final last7 = [for (var i = 6; i >= 0; i--) stat(todayDate.subtract(Duration(days: i)))];

    // Sequência: dias seguidos com pelo menos uma tarefa concluída.
    // Se hoje ainda não tem nada concluído, a sequência conta até ontem.
    var streak = 0;
    var cursor = stat(todayDate).done > 0 ? todayDate : todayDate.subtract(const Duration(days: 1));
    while (stat(cursor).done > 0) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    // Melhor dia da semana (taxa de conclusão, com pelo menos 3 tarefas no histórico)
    final wdTotal = List.filled(7, 0);
    final wdDone = List.filled(7, 0);
    for (final t in daily) {
      if (t.date == null || !t.date!.isBefore(todayDate.add(const Duration(days: 1)))) continue;
      wdTotal[t.date!.weekday - 1]++;
      if (t.done) wdDone[t.date!.weekday - 1]++;
    }
    int? best;
    double? bestRate;
    for (var i = 0; i < 7; i++) {
      if (wdTotal[i] < 3) continue;
      final r = wdDone[i] / wdTotal[i];
      if (bestRate == null || r > bestRate) {
        best = i;
        bestRate = r;
      }
    }

    // Só conta o que já aconteceu (até hoje), não tarefas agendadas para o futuro
    final past = daily.where((t) => t.date != null && !t.date!.isAfter(todayDate)).toList();
    return StatsSummary(
      totalTasks: past.length,
      totalDone: past.where((t) => t.done).length,
      streak: streak,
      last7Days: last7,
      bestWeekday: best,
      bestWeekdayRate: bestRate,
    );
  }
}
