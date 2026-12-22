import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../ui.dart';
import '../week.dart';
import 'home.dart';

void taskForm(BuildContext context, [Todo? t]) {
  final store = StoreScope.of(context);
  showForm(context, t == null ? 'Add task' : 'Edit task', [
    Field('name', 'Task', initial: t?.name ?? '', required: true),
    Field('deadline', 'Deadline', initial: t?.deadline ?? '', type: FieldType.date),
    Field('estimatedHours', 'Estimated hours', initial: t?.estimatedHours?.toString() ?? '', type: FieldType.number),
  ], (v) => store.save('todos', t?.id, {
        'name': v['name'],
        'deadline': v['deadline'],
        'estimatedHours': numOrNull(v['estimatedHours']!),
      }, store.data!.todos, Todo.fromJson, (x) => x.id),
      onDelete: t == null ? null : () => _delete(context, t));
}

Future<void> _delete(BuildContext context, Todo t) {
  final store = StoreScope.of(context);
  return deleteWithUndo(context, t.name,
      remove: () => store.remove('todos', t.id, store.data!.todos, (Todo x) => x.id),
      restore: () => store.save('todos', null, t.body, store.data!.todos, Todo.fromJson, (x) => x.id));
}

Future<void> _toggle(BuildContext context, Todo t) async {
  final store = StoreScope.of(context);
  final err = await store.toggleTodo(t);
  if (!context.mounted) return;
  if (err != null) return showMessage(context, err, error: true);
  if (!t.done) return;
  showMessage(context, 'Done: ${t.name}', undo: () async {
    // Look it up again: a refresh since then replaces every record
    final now = store.data!.todos.where((x) => x.id == t.id && x.done).firstOrNull;
    final err = now == null ? null : await store.toggleTodo(now);
    if (err != null && context.mounted) showMessage(context, err, error: true);
  });
}

/// One task row, used by Today and Tasks. A function, not a widget: [context] must be the screen's,
/// because the row itself disappears when its task is ticked.
Widget taskTile(BuildContext context, Todo t) {
  final now = DateTime.now();
  final due = dueLabel(t.deadline, now);
  final date = DateTime.tryParse(t.deadline);
  final when = t.done && date != null ? shortDate(date, now) : due.text;
  final info = [if (when.isNotEmpty) when, if (t.estimatedHours != null) '${t.estimatedHours}h'].join(' · ');
  return ListTile(
    contentPadding: const EdgeInsets.fromLTRB(4, 0, 16, 0),
    horizontalTitleGap: 4,
    leading: Checkbox(value: t.done, semanticLabel: 'Done', onChanged: (_) => _toggle(context, t)),
    title: Text(t.name, style: t.done ? const TextStyle(decoration: TextDecoration.lineThrough, color: textMuted) : null),
    subtitle: info.isEmpty ? null : Text(info, style: mono.copyWith(fontSize: 13, color: due.overdue && !t.done ? danger : textMuted)),
    onTap: () => taskForm(context, t),
  );
}

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  String filter = 'pending';

  @override
  Widget build(BuildContext context) {
    final all = StoreScope.of(context).data!.todos;
    final shown = all.where((t) => filter == 'all' || (filter == 'done') == t.done).toList();

    return RefreshList(title: 'Tasks', children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'pending', label: Text('Pending')),
            ButtonSegment(value: 'done', label: Text('Done')),
            ButtonSegment(value: 'all', label: Text('All')),
          ],
          selected: {filter},
          onSelectionChanged: (s) => setState(() => filter = s.first),
        ),
      ),
      if (all.isEmpty)
        const EmptyHint('No tasks yet. Tap + to add one.')
      else if (shown.isEmpty)
        EmptyHint(filter == 'done' ? 'Nothing finished yet.' : 'All caught up!')
      else ...[
        RowList([
          for (final t in shown)
            Dismissible(
              key: ValueKey(t.id),
              direction: DismissDirection.endToStart,
              background: const ColoredBox(
                color: dangerFill,
                child: Align(alignment: Alignment.centerRight, child: Padding(padding: EdgeInsets.only(right: 24), child: Icon(Icons.delete_outline, color: Colors.white))),
              ),
              // A successful delete takes the row off the list; "false" slides it back if the server refused
              confirmDismiss: (_) async {
                await _delete(context, t);
                return false;
              },
              child: taskTile(context, t),
            ),
        ]),
        const EmptyHint('Tap a task to edit it. Swipe left to delete.'),
      ],
    ]);
  }
}
