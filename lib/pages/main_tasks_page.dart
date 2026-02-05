import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/database_helper.dart';
import '../models/task.dart';
import '../providers/auth_provider.dart';
import 'task_dialog.dart';

class MainTasksPage extends StatefulWidget {
  const MainTasksPage({super.key});

  @override
  State<MainTasksPage> createState() => _MainTasksPageState();
}

class _MainTasksPageState extends State<MainTasksPage> {
  List<Task> _tasks = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    final tasks = await DatabaseHelper.instance.loadMainTasks(auth.userId!);
    setState(() => _tasks = tasks);
  }

  Future<void> _save() async {
    final auth = context.read<AuthProvider>();
    await DatabaseHelper.instance.saveMainTasks(auth.userId!, _tasks);
  }

  Future<void> _addTask() async {
    final result = await showDialog(
      context: context,
      builder: (_) => const TaskDialog(),
    );

    if (result == null) return;

    setState(() {
      _tasks.add(
        Task(
          title: result['title'],
          important: result['important'],
          done: false,
          type: 'main',
        ),
      );
    });

    _save();
  }

  /// ✏️ EDITAR TAREFA PRINCIPAL AO CLICAR
  Future<void> _editTask(int index) async {
    final task = _tasks[index];

    final result = await showDialog(
      context: context,
      builder: (_) => TaskDialog(
        initialTitle: task.title,
        initialImportant: task.important,
      ),
    );

    if (result == null) return;

    setState(() {
      _tasks[index] = task.copyWith(
        title: result['title'],
        important: result['important'],
      );
    });

    _save();
  }

  void _toggleDone(int index, bool value) {
    setState(() {
      _tasks[index] = _tasks[index].copyWith(done: value);
    });
    _save();
  }

  void _remove(int index) {
    setState(() => _tasks.removeAt(index));
    _save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tarefas Principais'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addTask,
        backgroundColor: const Color(0xFF7B1E3C),
        child: const Icon(Icons.add),
      ),
      body: ListView.builder(
        itemCount: _tasks.length,
        itemBuilder: (_, index) {
          final task = _tasks[index];

          return ListTile(
            leading: Checkbox(
              value: task.done,
              onChanged: (v) => _toggleDone(index, v!),
            ),
            title: Text(
              task.title,
              style: TextStyle(
                decoration: task.done ? TextDecoration.lineThrough : null,
                color: task.important ? Colors.red : null,
              ),
            ),

            /// 👇 AGORA CLICAR = EDITAR
            onTap: () => _editTask(index),
            trailing: IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () => _remove(index),
            ),
          );
        },
      ),
    );
  }
}
