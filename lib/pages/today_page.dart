import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../core/dates.dart';
import '../core/theme.dart';
import '../data/database_helper.dart';
import '../models/task.dart';
import '../providers/auth_provider.dart';
import '../services/completion_predictor.dart';
import '../widgets/app_menu.dart';
import '../widgets/common.dart';
import '../widgets/task_tile.dart';
import 'daily_review_sheet.dart';
import 'task_sheet.dart';

/// Aba "Hoje": calendário + tarefas do dia selecionado.
class TodayPage extends StatefulWidget {
  const TodayPage({super.key});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  final _db = DatabaseHelper.instance;
  final _predictor = CompletionPredictor();

  DateTime _selected = today();
  DateTime _focused = today();
  CalendarFormat _format = CalendarFormat.week;

  List<Task> _tasks = [];
  Map<String, DayCount> _counts = {};
  bool _loading = true;
  bool _reviewChecked = false;

  /// Fixo durante a vida da tela (o HomeShell é recriado ao trocar de usuário).
  late final int _userId = context.read<AuthProvider>().userId!;

  @override
  void initState() {
    super.initState();
    _load().then((_) => _maybeShowReview());
  }

  // ------------------------------------------------------------------ dados
  Future<void> _load() async {
    final userId = _userId;
    final tasks = await _db.tasksForDay(userId, _selected);
    await _loadCounts();
    final history = await _db.allDailyTasks(userId);
    _predictor.train(history.where((t) => t.date!.isBefore(today())));
    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _loading = false;
    });
  }

  Future<void> _loadCounts() async {
    final first = DateTime(_focused.year, _focused.month, 1).subtract(const Duration(days: 7));
    final last = DateTime(_focused.year, _focused.month + 1, 0).add(const Duration(days: 7));
    final counts = await _db.dayCounts(_userId, first, last);
    if (mounted) setState(() => _counts = counts);
  }

  /// A revisão abre sozinha uma vez por dia, depois das 20h, se houver tarefas hoje.
  Future<void> _maybeShowReview() async {
    if (_reviewChecked || !mounted) return;
    _reviewChecked = true;
    final now = DateTime.now();
    if (now.hour < 20 || !sameDay(_selected, now) || _tasks.isEmpty) return;
    if (await _db.isReviewed(_userId, now)) return;
    if (mounted) await _openReview();
  }

  Future<void> _openReview() async {
    final changed = await DailyReviewSheet.show(context, userId: _userId, day: today());
    if (changed) await _load();
  }

  // ------------------------------------------------------------------ ações
  Future<void> _add() async {
    final draft = await TaskSheet.show(context, initialDate: _selected, predictor: _predictor);
    if (draft == null) return;
    await _db.insertTask(
      _userId,
      Task(title: draft.title, notes: draft.notes, important: draft.important, date: draft.date),
    );
    await _load();
    if (mounted && draft.date != null && !sameDay(draft.date!, _selected)) {
      showSnack(
        context,
        'Tarefa criada para ${friendlyDay(draft.date!).toLowerCase()}',
        actionLabel: 'Ver',
        onAction: () => _select(draft.date!),
      );
    }
  }

  Future<void> _edit(Task task) async {
    final draft = await TaskSheet.show(context, task: task, predictor: _predictor);
    if (draft == null) return;
    await _db.updateTask(
      _userId,
      task.copyWith(title: draft.title, notes: draft.notes, important: draft.important, date: draft.date),
    );
    await _load();
  }

  Future<void> _toggle(Task task) async {
    final updated = task.toggleDone();
    setState(() {
      _tasks = [for (final t in _tasks) t.id == task.id ? updated : t]..sort(Task.compareForList);
    });
    await _db.updateTask(_userId, updated);
    await _loadCounts();
    if (!mounted) return;
    if (updated.done && _tasks.every((t) => t.done)) {
      showSnack(context, 'Tudo concluído por ${friendlyDay(_selected).toLowerCase()}! 🎉');
    }
  }

  Future<void> _delete(Task task) async {
    setState(() => _tasks = _tasks.where((t) => t.id != task.id).toList());
    await _db.deleteTask(_userId, task.id!);
    await _loadCounts();
    if (!mounted) return;
    showSnack(
      context,
      'Tarefa apagada',
      actionLabel: 'Desfazer',
      onAction: () async {
        await _db.insertTask(_userId, task.copyWith(createdAt: task.createdAt));
        await _load();
      },
    );
  }

  Future<void> _movePendingToToday() async {
    final moved = await _db.movePendingTasks(_userId, _selected, today());
    if (!mounted) return;
    showSnack(context, '$moved tarefa${moved > 1 ? 's' : ''} movida${moved > 1 ? 's' : ''} para hoje');
    _select(today());
  }

  void _select(DateTime day) {
    setState(() {
      _selected = dateOnly(day);
      _focused = dateOnly(day);
      _loading = true;
    });
    _load();
  }

  // ------------------------------------------------------------------ UI
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final scheme = Theme.of(context).colorScheme;
    final isToday = sameDay(_selected, DateTime.now());
    final isPast = _selected.isBefore(today());
    final done = _tasks.where((t) => t.done).length;
    final pending = _tasks.length - done;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${greeting()}, ${auth.username} 👋', style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(
              longDate(DateTime.now()),
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          if (!isToday)
            IconButton(
              tooltip: 'Voltar para hoje',
              icon: const Icon(Icons.today_rounded),
              onPressed: () => _select(today()),
            ),
          IconButton(
            tooltip: 'Revisão do dia',
            icon: const Icon(Icons.nightlight_outlined),
            onPressed: _openReview,
          ),
          const AppMenu(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nova tarefa'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _calendar(scheme)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            friendlyDay(_selected),
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _tasks.isEmpty
                                ? 'Nada planejado'
                                : pending == 0
                                    ? 'Tudo concluído ✨'
                                    : '$pending pendente${pending > 1 ? 's' : ''} · $done concluída${done != 1 ? 's' : ''}',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    ProgressRing(done: done, total: _tasks.length),
                  ],
                ),
              ),
            ),
            if (isPast && pending > 0)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: AppCard(
                    color: scheme.primaryContainer.withAlpha(120),
                    padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                    child: Row(
                      children: [
                        Icon(Icons.history_rounded, color: scheme.primary),
                        const SizedBox(width: 10),
                        Expanded(child: Text('Ficaram $pending pendente${pending > 1 ? 's' : ''} neste dia')),
                        TextButton(onPressed: _movePendingToToday, child: const Text('Levar para hoje')),
                      ],
                    ),
                  ),
                ),
              ),
            if (_loading)
              const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
            else if (_tasks.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: isPast ? Icons.event_busy_rounded : Icons.wb_sunny_outlined,
                  title: isPast ? 'Nenhuma tarefa neste dia' : 'Dia livre por enquanto',
                  subtitle: isPast ? null : 'Toque em "Nova tarefa" para planejar.',
                ),
              )
            else
              SliverList.builder(
                itemCount: _tasks.length,
                itemBuilder: (_, i) {
                  final t = _tasks[i];
                  return TaskTile(
                    key: ValueKey(t.id),
                    task: t,
                    probability: isPast ? null : _predictor.probability(t.title, important: t.important, date: t.date),
                    onToggle: () => _toggle(t),
                    onEdit: () => _edit(t),
                    onDelete: () => _delete(t),
                  );
                },
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),
      ),
    );
  }

  Widget _calendar(ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
        child: TableCalendar<int>(
          locale: 'pt_BR',
          firstDay: DateTime(2020),
          lastDay: DateTime(2100, 12, 31),
          focusedDay: _focused,
          calendarFormat: _format,
          availableCalendarFormats: const {CalendarFormat.week: 'Semana', CalendarFormat.month: 'Mês'},
          startingDayOfWeek: StartingDayOfWeek.monday,
          selectedDayPredicate: (d) => isSameDay(d, _selected),
          onDaySelected: (selected, _) => _select(selected),
          onFormatChanged: (f) => setState(() => _format = f),
          onPageChanged: (focused) {
            _focused = dateOnly(focused);
            _loadCounts();
          },
          eventLoader: (day) {
            final c = _counts[dateKey(day)];
            if (c == null) return const [];
            return List.filled(c.total > 3 ? 3 : c.total, c.done == c.total ? 1 : 0);
          },
          headerStyle: HeaderStyle(
            titleCentered: true,
            formatButtonShowsNext: false,
            formatButtonDecoration: BoxDecoration(
              border: Border.all(color: scheme.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
            titleTextFormatter: (date, locale) => capitalize(longMonth(date)),
            titleTextStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          daysOfWeekStyle: DaysOfWeekStyle(
            weekdayStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
            weekendStyle: TextStyle(color: scheme.primary, fontSize: 12),
          ),
          calendarStyle: CalendarStyle(
            outsideDaysVisible: false,
            todayDecoration: BoxDecoration(color: scheme.primaryContainer, shape: BoxShape.circle),
            todayTextStyle: TextStyle(color: scheme.onPrimaryContainer, fontWeight: FontWeight.w700),
            selectedDecoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
            selectedTextStyle: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w700),
            weekendTextStyle: TextStyle(color: scheme.primary),
            markersMaxCount: 3,
            markerSize: 5,
            markerMargin: const EdgeInsets.symmetric(horizontal: 1),
          ),
          calendarBuilders: CalendarBuilders<int>(
            markerBuilder: (context, day, events) {
              if (events.isEmpty) return null;
              final allDone = events.first == 1;
              return Positioned(
                bottom: 5,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < events.length; i++)
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: allDone ? AppTheme.success : scheme.primary,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
