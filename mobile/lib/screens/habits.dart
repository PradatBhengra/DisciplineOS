import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../ui.dart';
import '../week.dart';
import 'home.dart';

void habitForm(BuildContext context, [Habit? h]) {
  final store = StoreScope.of(context);
  showForm(context, h == null ? 'Add habit' : 'Edit habit', [Field('name', 'Habit name', initial: h?.name ?? '', required: true)],
      (v) => store.save('habits', h?.id, {'name': v['name']}, store.data!.habits, Habit.fromJson, (x) => x.id),
      onDelete: h == null
          ? null
          : () async {
              // Asks first, unlike the other lists: the ticked days go too, and Undo couldn't bring them back
              if (await confirmDelete(context, '"${h.name}" and its history') && context.mounted) {
                await attempt(context, () => store.remove('habits', h.id, store.data!.habits, (Habit x) => x.id));
              }
            });
}

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});
  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  int offset = 0;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final d = store.data!;
    final now = DateTime.now();
    final wk = weekKey(now, offset);
    final start = weekStart(now, offset);
    final label = offset == 0 ? 'This week' : offset < 0 ? '${-offset} wk ago' : 'In $offset wk';

    return RefreshList(title: 'Habits', children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(onPressed: () => setState(() => offset--), icon: const Icon(Icons.chevron_left), tooltip: 'Previous week'),
        SizedBox(width: 120, child: Text(label, textAlign: TextAlign.center, style: mono.copyWith(fontSize: 14))),
        IconButton(onPressed: () => setState(() => offset++), icon: const Icon(Icons.chevron_right), tooltip: 'Next week'),
      ]),
      if (d.habits.isEmpty) const EmptyHint('No habits yet. Tap + to add one.'),
      for (final h in d.habits)
        Card(
          child: Builder(builder: (_) {
            final count = dayNames.where((day) => store.isChecked(h.id, wk, day)).length;
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
                child: Row(children: [
                  Expanded(child: Text(h.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
                  IconButton(tooltip: 'Edit ${h.name}', onPressed: () => habitForm(context, h), icon: const Icon(Icons.edit_outlined, size: 20, color: textMuted)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(children: [
                  AsciiBar(count, 7, size: 16),
                  const SizedBox(width: 10),
                  Text('$count/7', semanticsLabel: '$count of 7 days', style: mono.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
                ]),
              ),
              const SizedBox(height: 8),
              Row(children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: _DayToggle(
                      label: dayNames[i],
                      date: DateTime(start.year, start.month, start.day + i).day,
                      isToday: offset == 0 && dayNames[i] == todayName(now),
                      checked: store.isChecked(h.id, wk, dayNames[i]),
                      onTap: () async {
                        final err = await store.toggleHabit(h.id, wk, dayNames[i]);
                        if (err != null && context.mounted) showMessage(context, err, error: true);
                      },
                    ),
                  ),
              ]),
              const SizedBox(height: 8),
            ]);
          }),
        ),
    ]);
  }
}

class _DayToggle extends StatelessWidget {
  const _DayToggle({required this.label, required this.date, required this.isToday, required this.checked, required this.onTap});
  final String label;
  final int date;
  final bool isToday, checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        checked: checked,
        label: '$label $date${isToday ? ', today' : ''}',
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 64,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(label.substring(0, 1), style: mono.copyWith(color: isToday ? textPrimary : textMuted, fontSize: 12, fontWeight: isToday ? FontWeight.w700 : null)),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: checked ? accent : Colors.transparent,
                  border: Border.all(color: checked || isToday ? accent : const Color(0xFF444444)),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: checked ? const Icon(Icons.check, size: 18, color: Colors.white) : Text('$date', style: mono.copyWith(fontSize: 13)),
              ),
            ]),
          ),
        ),
      );
}
