import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../ui.dart';
import '../week.dart';
import 'home.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  String filter = 'pending';

  void _form([Todo? t]) {
    final store = StoreScope.of(context);
    showForm(context, t == null ? 'Add task' : 'Edit task', [
      Field('name', 'Task', initial: t?.name ?? '', required: true),
      Field('deadline', 'Deadline', initial: t?.deadline ?? '', type: FieldType.date),
      Field('estimatedHours', 'Estimated hours', initial: t?.estimatedHours?.toString() ?? '', type: FieldType.number),
    ], (v) => store.save('todos', t?.id, {
          'name': v['name'],
          'deadline': v['deadline'],
          'estimatedHours': numOrNull(v['estimatedHours']!),
        }, store.data!.todos, Todo.fromJson, (x) => x.id));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final all = store.data!.todos;
    final shown = all.where((t) => filter == 'all' || (filter == 'done') == t.done).toList();
    final today = dateKey(DateTime.now());

    return Scaffold(
      floatingActionButton: FloatingActionButton(onPressed: _form, tooltip: 'Add task', child: const Icon(Icons.add)),
      body: RefreshList(title: 'Tasks', children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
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
        if (all.isEmpty) const EmptyHint('No tasks yet. Tap + to add one.') else if (shown.isEmpty) const EmptyHint('Nothing here.'),
        for (final t in shown)
          Card(
            child: ListTile(
              leading: Checkbox(
                value: t.done,
                onChanged: (_) async {
                  final err = await store.toggleTodo(t);
                  if (err != null && context.mounted) showMessage(context, err, error: true);
                },
              ),
              title: Text(t.name, style: t.done ? const TextStyle(decoration: TextDecoration.lineThrough, color: textMuted) : null),
              subtitle: (t.deadline.isEmpty && t.estimatedHours == null)
                  ? null
                  : Text(
                      [if (t.deadline.isNotEmpty) t.deadline, if (t.estimatedHours != null) '${t.estimatedHours}h'].join(' · '),
                      style: TextStyle(color: !t.done && t.deadline.isNotEmpty && t.deadline.compareTo(today) < 0 ? danger : textMuted),
                    ),
              onTap: () => _form(t),
              trailing: IconButton(
                tooltip: 'Delete task',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await confirmDelete(context, '"${t.name}"') && context.mounted) {
                    await attempt(context, () => store.remove('todos', t.id, all, (Todo x) => x.id));
                  }
                },
              ),
            ),
          ),
      ]),
    );
  }
}
