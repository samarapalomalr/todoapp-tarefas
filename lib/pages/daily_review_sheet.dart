import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../core/theme.dart';
import '../data/database_helper.dart';
import '../models/task.dart';
import '../widgets/common.dart';

/// Revisão do fim do dia: mostra o resultado e permite levar as pendentes para amanhã.
/// Aparece sozinha uma vez por dia, a partir das 20h, e também pode ser aberta pelo botão 🌙.
class DailyReviewSheet extends StatefulWidget {
  const DailyReviewSheet({super.key, required this.userId, required this.day});

  final int userId;
  final DateTime day;

  /// Retorna `true` se algo mudou (para a tela recarregar).
  static Future<bool> show(BuildContext context, {required int userId, required DateTime day}) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => DailyReviewSheet(userId: userId, day: day),
    );
    return changed ?? false;
  }

  @override
  State<DailyReviewSheet> createState() => _DailyReviewSheetState();
}

class _DailyReviewSheetState extends State<DailyReviewSheet> {
  final _db = DatabaseHelper.instance;
  List<Task> _tasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final tasks = await _db.tasksForDay(widget.userId, widget.day);
    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _loading = false;
    });
  }

  Future<void> _finish({bool movePending = false}) async {
    final done = _tasks.where((t) => t.done).length;
    if (movePending) {
      await _db.movePendingTasks(widget.userId, widget.day, widget.day.add(const Duration(days: 1)));
    }
    await _db.saveReview(widget.userId, widget.day, _tasks.length, done);
    if (mounted) Navigator.pop(context, true);
  }

  String _message(double rate) {
    if (rate >= 1) return 'Dia perfeito! Tudo concluído 🎉';
    if (rate >= 0.7) return 'Ótimo dia! Quase tudo feito 👏';
    if (rate >= 0.4) return 'Bom progresso. Amanhã tem mais 💪';
    return 'Dias assim acontecem. Amanhã é um novo começo 🌱';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = _tasks.where((t) => t.done).toList();
    final pending = _tasks.where((t) => !t.done).toList();
    final rate = _tasks.isEmpty ? 0.0 : done.length / _tasks.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: _loading
          ? const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()))
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Revisão do dia',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(longDate(widget.day), style: TextStyle(color: scheme.onSurfaceVariant)),
                const SizedBox(height: 20),
                if (_tasks.isEmpty)
                  const EmptyState(
                    icon: Icons.nightlight_round,
                    title: 'Nenhuma tarefa neste dia',
                    subtitle: 'Que tal planejar o dia de amanhã?',
                  )
                else ...[
                  Row(
                    children: [
                      ProgressRing(done: done.length, total: _tasks.length, size: 76),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${(rate * 100).round()}% concluído',
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(_message(rate)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        if (pending.isNotEmpty) ...[
                          _SectionTitle('Ficaram pendentes (${pending.length})'),
                          for (final t in pending) _ReviewLine(task: t),
                          const SizedBox(height: 12),
                        ],
                        if (done.isNotEmpty) ...[
                          _SectionTitle('Concluídas (${done.length})'),
                          for (final t in done) _ReviewLine(task: t),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                if (pending.isNotEmpty) ...[
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => _finish(movePending: true),
                    icon: const Icon(Icons.redo_rounded),
                    label: Text('Levar ${pending.length} pendente${pending.length > 1 ? 's' : ''} para amanhã'),
                  ),
                  const SizedBox(height: 10),
                ],
                FilledButton(
                  onPressed: _tasks.isEmpty ? () => Navigator.pop(context, false) : () => _finish(),
                  child: Text(_tasks.isEmpty ? 'Fechar' : 'Concluir revisão'),
                ),
              ],
            ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
      );
}

class _ReviewLine extends StatelessWidget {
  const _ReviewLine({required this.task});
  final Task task;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            task.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 20,
            color: task.done ? AppTheme.success : Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(task.title)),
          if (task.important) const Icon(Icons.star_rounded, size: 18, color: AppTheme.star),
        ],
      ),
    );
  }
}
