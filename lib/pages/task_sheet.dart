import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../core/theme.dart';
import '../models/task.dart';
import '../services/completion_predictor.dart';
import '../widgets/task_tile.dart';

/// O que o usuário preencheu na folha de nova tarefa / edição.
class TaskDraft {
  final String title;
  final String notes;
  final bool important;
  final DateTime? date;
  const TaskDraft({required this.title, required this.notes, required this.important, this.date});
}

/// Folha que sobe de baixo para criar ou editar uma tarefa.
class TaskSheet extends StatefulWidget {
  const TaskSheet({super.key, this.task, this.initialDate, this.withDate = true, this.predictor, this.isGoal = false});

  final Task? task;
  final DateTime? initialDate;
  final bool withDate;
  final bool isGoal;
  final CompletionPredictor? predictor;

  static Future<TaskDraft?> show(
    BuildContext context, {
    Task? task,
    DateTime? initialDate,
    bool withDate = true,
    bool isGoal = false,
    CompletionPredictor? predictor,
  }) {
    return showModalBottomSheet<TaskDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => TaskSheet(
        task: task,
        initialDate: initialDate,
        withDate: withDate,
        isGoal: isGoal,
        predictor: predictor,
      ),
    );
  }

  @override
  State<TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<TaskSheet> {
  late final TextEditingController _title;
  late final TextEditingController _notes;
  late bool _important;
  late DateTime _date;
  String? _error;

  bool get _editing => widget.task != null;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.task?.title ?? '');
    _notes = TextEditingController(text: widget.task?.notes ?? '');
    _important = widget.task?.important ?? false;
    _date = dateOnly(widget.task?.date ?? widget.initialDate ?? DateTime.now());
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Dê um nome para a tarefa.');
      return;
    }
    Navigator.pop(
      context,
      TaskDraft(
        title: title,
        notes: _notes.text.trim(),
        important: _important,
        date: widget.withDate ? _date : null,
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Escolha o dia da tarefa',
    );
    if (picked != null) setState(() => _date = dateOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = today();
    final tomorrow = now.add(const Duration(days: 1));
    final isCustomDate = !sameDay(_date, now) && !sameDay(_date, tomorrow);

    final probability = (widget.predictor != null && _title.text.trim().length >= 3)
        ? widget.predictor!.probability(_title.text, important: _important, date: widget.withDate ? _date : null)
        : null;

    final what = widget.isGoal ? 'meta' : 'tarefa';

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _editing ? 'Editar $what' : (widget.isGoal ? 'Nova meta' : 'Nova tarefa'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _title,
              autofocus: !_editing,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: widget.isGoal ? 'Ex.: Terminar o TCC' : 'O que você precisa fazer?',
                errorText: _error,
                prefixIcon: const Icon(Icons.edit_outlined),
              ),
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notes,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Notas (opcional)',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  avatar: Icon(Icons.star_rounded, size: 18, color: _important ? AppTheme.star : scheme.outline),
                  label: const Text('Importante'),
                  selected: _important,
                  showCheckmark: false,
                  onSelected: (v) => setState(() => _important = v),
                ),
                if (widget.withDate) ...[
                  ChoiceChip(
                    label: const Text('Hoje'),
                    selected: sameDay(_date, now),
                    onSelected: (_) => setState(() => _date = now),
                  ),
                  ChoiceChip(
                    label: const Text('Amanhã'),
                    selected: sameDay(_date, tomorrow),
                    onSelected: (_) => setState(() => _date = tomorrow),
                  ),
                  ChoiceChip(
                    avatar: const Icon(Icons.event_rounded, size: 18),
                    label: Text(isCustomDate ? friendlyDay(_date) : 'Outro dia'),
                    selected: isCustomDate,
                    onSelected: (_) => _pickDate(),
                  ),
                ],
              ],
            ),
            if (probability != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  ChanceBadge(probability: probability),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'estimada pela IA com base no seu histórico',
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _save,
              icon: Icon(_editing ? Icons.check_rounded : Icons.add_rounded),
              label: Text(_editing ? 'Salvar alterações' : 'Adicionar'),
            ),
          ],
        ),
      ),
    );
  }
}
