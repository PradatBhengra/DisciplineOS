import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../ui.dart';
import 'home.dart';

class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  static void form(BuildContext context, [Attendance? a]) {
    final store = StoreScope.of(context);
    showForm(context, a == null ? 'Add subject' : 'Edit subject', [
      Field('name', 'Subject', initial: a?.name ?? '', required: true),
      Field('totalClasses', 'Total classes', initial: '${a?.totalClasses ?? 0}', type: FieldType.number),
      Field('attended', 'Attended', initial: '${a?.attended ?? 0}', type: FieldType.number),
    ], (v) => store.save('attendance', a?.id, {
          'name': v['name'],
          'totalClasses': numOrNull(v['totalClasses']!)?.toInt() ?? 0,
          'attended': numOrNull(v['attended']!)?.toInt() ?? 0,
        }, store.data!.attendance, Attendance.fromJson, (x) => x.id));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final list = store.data!.attendance;

    return Scaffold(
      floatingActionButton: FloatingActionButton(onPressed: () => form(context), tooltip: 'Add subject', child: const Icon(Icons.add)),
      body: RefreshList(title: 'Attendance', children: [
        if (list.isEmpty) const EmptyHint('No subjects yet. Tap + to add one.'),
        for (final a in list)
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(a.name, style: Theme.of(context).textTheme.titleMedium)),
                  Text('${a.percentage}%',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: a.percentage >= 75 ? good : danger)),
                  PopupMenuButton<String>(
                    tooltip: 'Subject options',
                    onSelected: (act) async {
                      if (act == 'edit') return form(context, a);
                      if (await confirmDelete(context, '"${a.name}"') && context.mounted) {
                        await attempt(context, () => store.remove('attendance', a.id, list, (Attendance x) => x.id));
                      }
                    },
                    itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit counts')), PopupMenuItem(value: 'delete', child: Text('Delete'))],
                  ),
                ]),
                Text('${a.attended} attended of ${a.totalClasses}', style: const TextStyle(color: textMuted)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => _mark(context, a, 'present'),
                      child: const Text('Present'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(onPressed: () => _mark(context, a, 'absent'), child: const Text('Absent')),
                  ),
                  const SizedBox(width: 8),
                ]),
              ]),
            ),
          ),
      ]),
    );
  }

  Future<void> _mark(BuildContext context, Attendance a, String status) async {
    final ok = await attempt(context, () => StoreScope.of(context).markAttendance(a.id, status));
    if (ok && context.mounted) showMessage(context, '${a.name}: marked $status');
  }
}
