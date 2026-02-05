import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/database_helper.dart';
import '../models/task.dart';
import '../providers/auth_provider.dart';

class DailyReviewDialog extends StatefulWidget {
  final DateTime date;

  const DailyReviewDialog({
    super.key,
    required this.date,
  });

  @override
  State<DailyReviewDialog> createState() => _DailyReviewDialogState();
}

class _DailyReviewDialogState extends State<DailyReviewDialog> {
  List<Task> _tasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    if (auth.userId == null) return;

    final tasks = await DatabaseHelper.instance
        .loadTasksForReview(auth.userId!, widget.date);

    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _loading = false;
    });
  }

  Future<void> _confirm() async {
    final auth = context.read<AuthProvider>();
    if (auth.userId == null) return;

    await DatabaseHelper.instance.saveDailyReview(
      auth.userId!,
      widget.date,
      _tasks,
    );

    if (!mounted) return;
    Navigator.pop(context);
  }

  Widget _taskTile(Task t) {
    return ListTile(
      dense: true,
      title: Text(t.title),
      leading: Icon(
        t.done ? Icons.check_circle : Icons.cancel,
        color: t.done ? Colors.green : Colors.red,
        size: 20,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final doneTasks = _tasks.where((t) => t.done).toList();
    final pendingTasks = _tasks.where((t) => !t.done).toList();

    final dateStr = '${widget.date.day.toString().padLeft(2, '0')}/'
        '${widget.date.month.toString().padLeft(2, '0')}/'
        '${widget.date.year}';

    return AlertDialog(
      title: Text('Revisão do dia — $dateStr'),
      content: SizedBox(
        width: double.maxFinite,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _tasks.isEmpty
                ? const Text('Nenhuma tarefa neste dia.')
                : ListView(
                    shrinkWrap: true,
                    children: [
                      if (pendingTasks.isNotEmpty) ...[
                        const Text(
                          'Pendentes',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        ...pendingTasks.map(_taskTile),
                      ],
                      if (doneTasks.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Concluídas',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        ...doneTasks.map(_taskTile),
                      ],
                    ],
                  ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Depois'),
        ),
        ElevatedButton(
          onPressed: _confirm,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF7B1E3C),
          ),
          child: const Text('Confirmar'),
        ),
      ],
    );
  }
}
