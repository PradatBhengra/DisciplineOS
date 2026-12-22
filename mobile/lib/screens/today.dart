import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../ui.dart';
import '../week.dart';
import 'home.dart';
import 'tasks.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  String _greeting(DateTime now) => now.hour < 12 ? 'Good morning' : now.hour < 17 ? 'Good afternoon' : 'Good evening';

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final d = store.data!;
    final now = DateTime.now();
    final wk = weekKey(now), day = todayName(now);
    final low = d.attendance.where((a) => a.low).toList();
    // Pending tasks by deadline, undated last
    final pending = d.todos.where((t) => !t.done).toList()
      ..sort((a, b) => (a.deadline.isEmpty ? '9999' : a.deadline).compareTo(b.deadline.isEmpty ? '9999' : b.deadline));
    final overdue = pending.where((t) => dueLabel(t.deadline, now).overdue).length;
    final done = d.habits.where((h) => store.isChecked(h.id, wk, day)).length;
    final first = store.userName.split(' ').first;

    return RefreshList(children: [
      _Banner(first.isEmpty ? _greeting(now) : '${_greeting(now)}, $first'),
      Card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (d.habits.isEmpty)
            const EmptyHint('No habits yet. Add one in the Habits tab.')
          else
            _DayStatus(done, d.habits.length),
          if (low.isNotEmpty || overdue > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(children: [
                const Icon(Icons.warning_amber_rounded, size: 18, color: danger),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    [
                      if (low.isNotEmpty) '${low.length} ${low.length == 1 ? 'subject' : 'subjects'} under 75%',
                      if (overdue > 0) '$overdue overdue',
                    ].join(' · '),
                    style: mono.copyWith(fontSize: 13, color: danger),
                  ),
                ),
              ]),
            ),
          for (final h in d.habits) ...[
            const Divider(),
            CheckboxListTile(
              value: store.isChecked(h.id, wk, day),
              title: Text(h.name),
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (on) async {
                if (on == true && done == d.habits.length - 1) HapticFeedback.mediumImpact(); // the last one: day done
                final err = await store.toggleHabit(h.id, wk, day);
                if (err != null && context.mounted) showMessage(context, err, error: true);
              },
            ),
          ],
        ]),
      ),
      if (low.isNotEmpty) ...[
        const SectionTitle('Attendance under 75%'),
        RowList([
          for (final a in low)
            ListTile(
              title: Text(a.name),
              subtitle: Text(a.advice, style: const TextStyle(color: textMuted)),
              trailing: Text('${a.percentage}%', style: mono.copyWith(fontSize: 22, fontWeight: FontWeight.w700, color: danger)),
            ),
        ]),
      ],
      const SectionTitle('Next tasks'),
      if (pending.isEmpty) const EmptyHint('All caught up!') else RowList([for (final t in pending.take(5)) taskTile(context, t)]),
      if (pending.length > 5) EmptyHint('${pending.length - 5} more in the Tasks tab'),
    ]);
  }
}

/// The website's pixel-art hero. The animation stops when the phone's animations are off.
class _Banner extends StatelessWidget {
  const _Banner(this.greeting);
  final String greeting;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
        child: Stack(children: [
          Positioned.fill(
            child: Image.asset('assets/hero-banner.gif', fit: BoxFit.cover, filterQuality: FilterQuality.none, excludeFromSemantics: true),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xE6000000), Color(0xB3000000), Color(0x00000000)], stops: [0, 0.35, 0.7]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 124, 16, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(
                header: true,
                child: Text(greeting, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.5)),
              ),
              const SizedBox(height: 2),
              const Text('Consistency beats motivation. Show up every day.', style: TextStyle(color: Color(0xFFCCCCCC))),
            ]),
          ),
        ]),
      );
}

/// How the day stands: the one big number on the screen. Turns green when every habit is ticked.
class _DayStatus extends StatelessWidget {
  const _DayStatus(this.done, this.total);
  final int done, total;

  @override
  Widget build(BuildContext context) {
    final complete = done == total;
    final color = complete ? good : textPrimary;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          AnimatedDefaultTextStyle(
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            style: mono.copyWith(fontSize: 52, height: 1, fontWeight: FontWeight.w700, letterSpacing: -2, color: color),
            child: Text('$done/$total', semanticsLabel: '$done of $total'),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(complete ? 'Day done' : 'habits done today', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: color)),
              // Past 10 habits the bar would wrap, and the number already says it
              if (total <= 10) ...[const SizedBox(height: 4), AsciiBar(done, total, color: color, size: 16)],
            ]),
          ),
        ]),
      ),
    );
  }
}
