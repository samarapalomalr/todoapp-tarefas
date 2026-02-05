import 'package:flutter/material.dart';

class TaskDialog extends StatefulWidget {
  final String? initialTitle;
  final bool initialImportant;

  const TaskDialog({
    super.key,
    this.initialTitle,
    this.initialImportant = false,
  });

  @override
  State<TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<TaskDialog> {
  late final TextEditingController _controller;
  bool _important = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialTitle ?? '');
    _important = widget.initialImportant;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final title = _controller.text.trim();

    if (title.isEmpty) {
      _showError('O título da tarefa não pode estar vazio.');
      return;
    }

    if (title.length < 3) {
      _showError('O título deve ter pelo menos 3 caracteres.');
      return;
    }

    Navigator.pop(context, {
      'title': title,
      'important': _important,
    });
  }

  void _showError(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Erro de validação'),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.initialTitle == null ? 'Nova tarefa' : 'Editar tarefa',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Título da tarefa',
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            value: _important,
            onChanged: (v) => setState(() => _important = v ?? false),
            title: const Text('Marcar como importante'),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF7B1E3C),
          ),
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
