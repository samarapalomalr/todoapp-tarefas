import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../providers/auth_provider.dart';
import '../data/database_helper.dart';
import '../models/task.dart';
import 'daily_review_dialog.dart';
import 'task_dialog.dart';
import 'main_tasks_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  DateTime _selectedDate = DateTime.now();
  List<Task> _tasks = [];

  @override
  void initState() {
    super.initState();
    _loadTasks();
    _checkDailyReview();
  }

  // =========================
  // DATABASE
  // =========================
  Future<void> _loadTasks() async {
    final auth = context.read<AuthProvider>();
    final tasks =
        await DatabaseHelper.instance.loadTasks(auth.userId!, _selectedDate);

    setState(() => _tasks = tasks);
  }

  Future<void> _saveTasks() async {
    final auth = context.read<AuthProvider>();
    await DatabaseHelper.instance
        .saveTasks(auth.userId!, _selectedDate, _tasks);
  }

  // =========================
  // DAILY REVIEW (21h)
  // =========================
  void _checkDailyReview() {
    final now = TimeOfDay.now();
    if (now.hour >= 21) {
      Future.delayed(Duration.zero, () {
        showDialog(
          context: context,
          builder: (_) => DailyReviewDialog(date: DateTime.now()),
        );
      });
    }
  }

  // =========================
  // ADD / EDIT TASK
  // =========================
  Future<void> _openTaskDialog({Task? task}) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => TaskDialog(
        initialTitle: task?.title,
        initialImportant: task?.important ?? false,
      ),
    );

    if (result == null) return;

    final newTask = Task(
      id: task?.id,
      title: result['title'],
      important: result['important'],
      done: task?.done ?? false,
      date: _selectedDate,
      type: 'daily',
    );

    setState(() {
      if (task == null) {
        _tasks.add(newTask);
      } else {
        final index = _tasks.indexOf(task);
        _tasks[index] = newTask;
      }
    });

    await _saveTasks();
  }

  void _toggleDone(Task task) async {
    final index = _tasks.indexOf(task);

    setState(() {
      _tasks[index] = task.copyWith(done: !task.done);
    });

    await _saveTasks();
  }

  void _removeTask(Task task) async {
    setState(() => _tasks.remove(task));
    await _saveTasks();
  }

  // =========================
  // UI
  // =========================
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Olá, ${auth.username}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flag),
            tooltip: 'Tarefas principais',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MainTasksPage(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              auth.logout();
              Navigator.pushReplacementNamed(context, '/');
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF7B1E3C),
        onPressed: () => _openTaskDialog(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          TableCalendar(
            focusedDay: _selectedDate,
            firstDay: DateTime(2020),
            lastDay: DateTime(2030),
            selectedDayPredicate: (d) => isSameDay(d, _selectedDate),
            onDaySelected: (day, _) async {
              await _saveTasks(); // 🔥 salva antes de trocar
              setState(() => _selectedDate = day);
              _loadTasks();
            },
          ),
          Expanded(
            child: _tasks.isEmpty
                ? const Center(
                    child: Text(
                      'Nenhuma tarefa para este dia',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: _tasks.length,
                    itemBuilder: (_, i) {
                      final t = _tasks[i];
                      return ListTile(
                        leading: Checkbox(
                          value: t.done,
                          onChanged: (_) => _toggleDone(t),
                        ),
                        title: Text(
                          t.title,
                          style: TextStyle(
                            decoration:
                                t.done ? TextDecoration.lineThrough : null,
                            color: t.important ? Colors.red : null,
                          ),
                        ),
                        onTap: () => _openTaskDialog(task: t), // ✨ editar
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => _removeTask(t),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
