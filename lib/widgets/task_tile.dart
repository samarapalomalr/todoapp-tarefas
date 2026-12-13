import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/task.dart';

/// Item da lista de tarefas.
///
/// - toque no círculo: concluir / desfazer
/// - toque no texto: editar
/// - deslizar para a direita: concluir
/// - deslizar para a esquerda: apagar
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    this.probability,
  });

  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  /// Chance de conclusão estimada pela IA (só para tarefas pendentes).
  final double? probability;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = task.done;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Dismissible(
        key: ValueKey('task-${task.id}'),
        background: _SwipeBackground(
          color: AppTheme.success,
          icon: done ? Icons.undo_rounded : Icons.check_rounded,
          label: done ? 'Reabrir' : 'Concluir',
          alignLeft: true,
        ),
        secondaryBackground: const _SwipeBackground(
          color: AppTheme.danger,
          icon: Icons.delete_outline_rounded,
          label: 'Apagar',
          alignLeft: false,
        ),
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            onToggle();
            return false; // não remove da lista, só marca
          }
          return true;
        },
        onDismissed: (_) => onDelete(),
        child: Material(
          color: done ? scheme.surfaceContainerLow.withAlpha(150) : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onEdit,
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: task.important && !done ? AppTheme.star.withAlpha(160) : scheme.outlineVariant.withAlpha(90),
                ),
              ),
              child: Row(
                children: [
                  _CheckCircle(done: done, onTap: onToggle),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                                  fontWeight: FontWeight.w500,
                                  decoration: done ? TextDecoration.lineThrough : null,
                                  color: done ? scheme.onSurfaceVariant.withAlpha(150) : scheme.onSurface,
                                ),
                            child: Text(task.title),
                          ),
                          if (task.notes.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              task.notes,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                            ),
                          ],
                          if (!done && probability != null) ...[
                            const SizedBox(height: 6),
                            ChanceBadge(probability: probability!),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (task.important)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Icon(
                        Icons.star_rounded,
                        size: 22,
                        color: done ? scheme.outline : AppTheme.star,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckCircle extends StatelessWidget {
  const _CheckCircle({required this.done, required this.onTap});

  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onTap,
      tooltip: done ? 'Reabrir' : 'Concluir',
      icon: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? AppTheme.success : Colors.transparent,
          border: Border.all(color: done ? AppTheme.success : scheme.outline, width: 2),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
          child: done
              ? const Icon(Icons.check_rounded, key: ValueKey('on'), size: 18, color: Colors.white)
              : const SizedBox(key: ValueKey('off')),
        ),
      ),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({required this.color, required this.icon, required this.label, required this.alignLeft});

  final Color color;
  final IconData icon;
  final String label;
  final bool alignLeft;

  @override
  Widget build(BuildContext context) {
    final content = [
      Icon(icon, color: Colors.white),
      const SizedBox(width: 8),
      Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
    ];
    return Container(
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: alignLeft ? Alignment.centerLeft : Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: alignLeft ? content : content.reversed.toList(),
      ),
    );
  }
}

/// Selo "IA · 72% de chance".
class ChanceBadge extends StatelessWidget {
  const ChanceBadge({super.key, required this.probability});

  final double probability;

  @override
  Widget build(BuildContext context) {
    final pct = (probability * 100).round();
    final color = pct >= 65
        ? AppTheme.success
        : pct >= 40
            ? AppTheme.star
            : AppTheme.danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome_rounded, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            '$pct% de chance',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}
