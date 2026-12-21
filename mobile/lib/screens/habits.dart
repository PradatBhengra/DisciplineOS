import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../ui.dart';
import '../week.dart';
import 'home.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});
  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  int offset = 0;

  void _form([Habit? h]) {
    final store = StoreScope.of(context);
    final d = store.data!;
    showForm(context, h == null ? 'Add habit' : 'Edit habit', [Field('name', 'Habit name', initial: h?.name ?? '', required: true)],
        (v) => store.save('habits', h?.id, {'name': v['name']}, d.habits, Habit.fromJson, (x) => x.id));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final d = store.data!;
    final now = DateTime.now();
    final wk = weekKey(now, offset);
    final start = weekStart(now, offset);
    final label = offset == 0 ? 'This week' : offset < 0 ? '${-offset} wk ago' : 'In $offset wk';

    return Scaffold(
      floatingActionButton: FloatingActionButton(onPressed: _form, tooltip: 'Add habit', child: const Icon(Icons.add)),
      body: RefreshList(title: 'Habits', children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(onPressed: () => setState(() => offset--), icon: const Icon(Icons.chevron_left), tooltip: 'Previous week'),
          SizedBox(width: 110, child: Text(label, textAlign: TextAlign.center)),
          IconButton(onPressed: () => setState(() => offset++), icon: const Icon(Icons.chevron_right), tooltip: 'Next week'),
        ]),
        if (d.habits.isEmpty) const EmptyHint('No habits yet. Tap + to add one.'),
        for (final h in d.habits)
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
              child: Builder(builder: (context) {
                final count = dayNames.where((day) => store.isChecked(h.id, wk, day)).length;
                final pct = (count / 7 * 100).round();
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(h.name, style: Theme.of(context).textTheme.titleMedium)),
                    PopupMenuButton<String>(
                      tooltip: 'Habit options',
                      onSelected: (a) async {
                        if (a == 'edit') return _form(h);
                        if (await confirmDelete(context, '"${h.name}" and its history') && context.mounted) {
                          await attempt(context, () => store.remove('habits', h.id, d.habits, (Habit x) => x.id));
                        }
                      },
                      itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Delete'))],
                    ),
                  ]),
                  Row(children: [AsciiBar(pct), const SizedBox(width: 8), Text('$pct%', style: const TextStyle(color: textMuted))]),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    for (var i = 0; i < 7; i++)
                      _DayToggle(
                        label: dayNames[i],
                        date: start.add(Duration(days: i)).day,
                        checked: store.isChecked(h.id, wk, dayNames[i]),
                        onTap: () async {
                          final err = await store.toggleHabit(h.id, wk, dayNames[i]);
                          if (err != null && context.mounted) showMessage(context, err, error: true);
                        },
                      ),
                  ]),
                ]);
              }),
            ),
          ),
      ]),
    );
  }
}

class _DayToggle extends StatelessWidget {
  const _DayToggle({required this.label, required this.date, required this.checked, required this.onTap});
  final String label;
  final int date;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        checked: checked,
        label: '$label $date',
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 40,
            height: 56,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(label.substring(0, 1), style: const TextStyle(color: textMuted, fontSize: 12)),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: checked ? accent : Colors.transparent,
                  border: Border.all(color: checked ? accent : borderColor),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: checked ? const Icon(Icons.check, size: 18, color: Colors.white) : Text('$date', style: const TextStyle(fontSize: 12)),
              ),
            ]),
          ),
        ),
      );
}
