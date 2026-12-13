import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/dates.dart';
import '../core/theme.dart';
import '../data/database_helper.dart';
import '../providers/auth_provider.dart';
import '../services/completion_predictor.dart';
import '../services/stats_service.dart';
import '../widgets/app_menu.dart';
import '../widgets/common.dart';

/// Aba "Progresso": sequência, taxa de conclusão, últimos 7 dias e a IA.
class StatsPage extends StatefulWidget {
  const StatsPage({super.key, required this.active});

  /// Recarrega sempre que a aba volta a ficar visível.
  final bool active;

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  StatsSummary? _summary;
  CompletionPredictor? _predictor;
  double? _accuracy;
  int _goalsDone = 0;
  int _goalsTotal = 0;

  @override
  void initState() {
    super.initState();
    if (widget.active) _load();
  }

  @override
  void didUpdateWidget(covariant StatsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _load();
  }

  Future<void> _load() async {
    final db = DatabaseHelper.instance;
    final userId = context.read<AuthProvider>().userId!;
    final daily = await db.allDailyTasks(userId);
    final goals = await db.mainTasks(userId);
    final history = daily.where((t) => t.date!.isBefore(today())).toList();
    final predictor = CompletionPredictor()..train(history);
    if (!mounted) return;
    setState(() {
      _summary = StatsService.compute(daily);
      _predictor = predictor;
      _accuracy = CompletionPredictor.holdoutAccuracy(history);
      _goalsDone = goals.where((g) => g.done).length;
      _goalsTotal = goals.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = _summary;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Seu progresso', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: const [AppMenu()],
      ),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.local_fire_department_rounded,
                          color: const Color(0xFFE8603C),
                          value: '${s.streak}',
                          label: s.streak == 1 ? 'dia seguido' : 'dias seguidos',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.donut_large_rounded,
                          color: Theme.of(context).colorScheme.primary,
                          value: '${(s.completionRate * 100).round()}%',
                          label: 'de conclusão',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.task_alt_rounded,
                          color: AppTheme.success,
                          value: '${s.totalDone}',
                          label: 'tarefas concluídas',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.flag_rounded,
                          color: AppTheme.star,
                          value: '$_goalsDone/$_goalsTotal',
                          label: 'metas alcançadas',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _WeekChart(days: s.last7Days),
                  if (s.bestWeekday != null) ...[
                    const SizedBox(height: 12),
                    AppCard(
                      child: Row(
                        children: [
                          const Icon(Icons.emoji_events_rounded, color: AppTheme.star),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  const TextSpan(text: 'Seu dia mais produtivo é '),
                                  TextSpan(
                                    text: weekdayNames[s.bestWeekday!],
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  TextSpan(text: ': ${(s.bestWeekdayRate! * 100).round()}% das tarefas concluídas.'),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  _AiCard(predictor: _predictor!, accuracy: _accuracy),
                ],
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.color, required this.value, required this.label});

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withAlpha(35), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 12),
          Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.days});

  final List<DayStat> days;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxTotal = days.fold<int>(1, (m, d) => d.total > m ? d.total : m);
    const barMax = 120.0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Últimos 7 dias', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 4),
          Row(
            children: [
              _Legend(color: scheme.primary, label: 'concluídas'),
              const SizedBox(width: 14),
              _Legend(color: scheme.surfaceContainerHighest, label: 'planejadas'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final d in days)
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        d.total == 0 ? '' : '${d.done}/${d.total}',
                        style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: barMax,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              Container(
                                width: 22,
                                height: d.total == 0 ? 4 : barMax * d.total / maxTotal,
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: barMax * d.done / maxTotal),
                                duration: const Duration(milliseconds: 600),
                                curve: Curves.easeOutCubic,
                                builder: (_, h, __) => Container(
                                  width: 22,
                                  height: h,
                                  decoration: BoxDecoration(
                                    color: d.total > 0 && d.done == d.total ? AppTheme.success : scheme.primary,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sameDay(d.day, DateTime.now()) ? 'hoje' : weekdayShort(d.day),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: sameDay(d.day, DateTime.now()) ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      );
}

class _AiCard extends StatelessWidget {
  const _AiCard({required this.predictor, required this.accuracy});

  final CompletionPredictor predictor;
  final double? accuracy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final good = predictor.strongestWords(done: true);
    final bad = predictor.strongestWords(done: false);

    return AppCard(
      color: scheme.primaryContainer.withAlpha(90),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: scheme.primary),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('IA de previsão de conclusão', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Um modelo Naive Bayes treinado no próprio celular com o seu histórico '
            '(palavras do título, importância e dia da semana) estima a chance de '
            'você concluir cada tarefa nova. Nenhum dado sai do aparelho.',
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35),
          ),
          const SizedBox(height: 14),
          if (!predictor.isReady)
            _Info(
              icon: Icons.hourglass_bottom_rounded,
              text: 'Faltam ${CompletionPredictor.minSamples - predictor.samples} tarefas em dias anteriores '
                  'para a IA começar a prever. Continue usando o app!',
            )
          else ...[
            _Info(icon: Icons.school_outlined, text: 'Treinada com ${predictor.samples} tarefas.'),
            if (accuracy != null)
              _Info(
                icon: Icons.verified_outlined,
                text: 'Acertou ${(accuracy! * 100).round()}% das previsões nas suas tarefas mais recentes.',
              ),
            if (good.isNotEmpty) _Words(title: 'Você costuma concluir', words: good, color: AppTheme.success),
            if (bad.isNotEmpty) _Words(title: 'Costumam ficar para depois', words: bad, color: AppTheme.danger),
          ],
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(text)),
          ],
        ),
      );
}

class _Words extends StatelessWidget {
  const _Words({required this.title, required this.words, required this.color});
  final String title;
  final List<String> words;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('$title:', style: const TextStyle(fontWeight: FontWeight.w600)),
            for (final w in words)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: color.withAlpha(35), borderRadius: BorderRadius.circular(99)),
                child: Text(w, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
              ),
          ],
        ),
      );
}
