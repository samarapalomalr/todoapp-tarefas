import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/database_helper.dart';
import '../models/task.dart';
import '../providers/auth_provider.dart';
import '../widgets/app_menu.dart';
import '../widgets/common.dart';
import '../widgets/task_tile.dart';
import 'task_sheet.dart';

/// Aba "Metas": objetivos sem data (as antigas "tarefas principais").
class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  final _db = DatabaseHelper.instance;
  List<Task> _goals = [];
  bool _loading = true;

  /// Fixo durante a vida da tela (o HomeShell é recriado ao trocar de usuário).
  late final int _userId = context.read<AuthProvider>().userId!;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final goals = await _db.mainTasks(_userId);
    if (!mounted) return;
    setState(() {
      _goals = goals;
      _loading = false;
    });
  }

  Future<void> _add() async {
    final draft = await TaskSheet.show(context, withDate: false, isGoal: true);
    if (draft == null) return;
    await _db.insertTask(
      _userId,
      Task(title: draft.title, notes: draft.notes, important: draft.important, type: TaskType.main),
    );
    await _load();
  }

  Future<void> _edit(Task goal) async {
    final draft = await TaskSheet.show(context, task: goal, withDate: false, isGoal: true);
    if (draft == null) return;
    await _db.updateTask(_userId, goal.copyWith(title: draft.title, notes: draft.notes, important: draft.important));
    await _load();
  }

  Future<void> _toggle(Task goal) async {
    final updated = goal.toggleDone();
    setState(() {
      _goals = [for (final g in _goals) g.id == goal.id ? updated : g]..sort(Task.compareForList);
    });
    await _db.updateTask(_userId, updated);
    if (mounted && updated.done) showSnack(context, 'Meta alcançada! 🏆');
  }

  Future<void> _delete(Task goal) async {
    setState(() => _goals = _goals.where((g) => g.id != goal.id).toList());
    await _db.deleteTask(_userId, goal.id!);
    if (!mounted) return;
    showSnack(
      context,
      'Meta apagada',
      actionLabel: 'Desfazer',
      onAction: () async {
        await _db.insertTask(_userId, goal);
        await _load();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = _goals.where((g) => g.done).length;
    final rate = _goals.isEmpty ? 0.0 : done / _goals.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Metas', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: const [AppMenu()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.flag_rounded),
        label: const Text('Nova meta'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _goals.isEmpty
              ? const EmptyState(
                  icon: Icons.flag_outlined,
                  title: 'Nenhuma meta ainda',
                  subtitle: 'Metas são objetivos sem data, como "Terminar o TCC" ou "Ler 10 livros".',
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 110),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '$done de ${_goals.length} metas alcançadas',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                                ),
                                const Spacer(),
                                Text(
                                  '${(rate * 100).round()}%',
                                  style: TextStyle(fontWeight: FontWeight.w800, color: scheme.primary, fontSize: 16),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: rate),
                                duration: const Duration(milliseconds: 500),
                                builder: (_, v, __) => LinearProgressIndicator(
                                  value: v,
                                  minHeight: 10,
                                  backgroundColor: scheme.surfaceContainerHighest,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    for (final g in _goals)
                      TaskTile(
                        key: ValueKey(g.id),
                        task: g,
                        onToggle: () => _toggle(g),
                        onEdit: () => _edit(g),
                        onDelete: () => _delete(g),
                      ),
                  ],
                ),
    );
  }
}
