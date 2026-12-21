import 'package:material_ui/material_ui.dart';

import '../ui.dart';
import '../week.dart';
import 'home.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  String _greeting(DateTime now) => now.hour < 12 ? 'Good morning' : now.hour < 17 ? 'Good afternoon' : 'Good evening';

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final d = store.data!;
    final now = DateTime.now();
    final wk = weekKey(now), day = todayName(now);
    final low = d.attendance.where((a) => a.totalClasses > 0 && a.percentage < 75).toList();
    // Pending tasks by deadline, undated last
    final pending = d.todos.where((t) => !t.done).toList()
      ..sort((a, b) => (a.deadline.isEmpty ? '9999' : a.deadline).compareTo(b.deadline.isEmpty ? '9999' : b.deadline));
    final today = dateKey(now);
    final first = store.userName.split(' ').first;

    return RefreshList(title: first.isEmpty ? _greeting(now) : '${_greeting(now)}, $first', children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: Text('Consistency beats motivation. Show up every day.', style: TextStyle(color: textMuted, fontStyle: FontStyle.italic)),
      ),
      const SectionTitle("Today's habits"),
      Card(
        child: d.habits.isEmpty
            ? const EmptyHint('No habits yet. Add one in the Habits tab.')
            : Column(children: [
                for (final h in d.habits)
                  CheckboxListTile(
                    value: store.isChecked(h.id, wk, day),
                    title: Text(h.name),
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (_) async {
                      final err = await store.toggleHabit(h.id, wk, day);
                      if (err != null && context.mounted) showMessage(context, err, error: true);
                    },
                  ),
              ]),
      ),
      if (low.isNotEmpty) ...[
        const SectionTitle('Attendance below 75%'),
        Card(
          child: Column(children: [
            for (final a in low)
              ListTile(title: Text(a.name), trailing: Text('${a.percentage}%', style: const TextStyle(color: danger, fontWeight: FontWeight.bold))),
          ]),
        ),
      ],
      const SectionTitle('Pending tasks'),
      Card(
        child: pending.isEmpty
            ? const EmptyHint('All caught up!')
            : Column(children: [
                for (final t in pending.take(5))
                  ListTile(
                    title: Text(t.name),
                    trailing: Text(t.deadline,
                        style: TextStyle(color: t.deadline.isNotEmpty && t.deadline.compareTo(today) < 0 ? danger : textMuted)),
                  ),
              ]),
      ),
    ]);
  }
}
