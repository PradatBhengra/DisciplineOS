import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../ui.dart';
import 'home.dart';

void attendanceForm(BuildContext context, [Attendance? a]) {
  final store = StoreScope.of(context);
  showForm(context, a == null ? 'Add subject' : 'Edit subject', [
    Field('name', 'Subject', initial: a?.name ?? '', required: true),
    Field('totalClasses', 'Total classes', initial: '${a?.totalClasses ?? 0}', type: FieldType.number),
    Field('attended', 'Attended', initial: '${a?.attended ?? 0}', type: FieldType.number),
  ], (v) => store.save('attendance', a?.id, {
        'name': v['name'],
        'totalClasses': numOrNull(v['totalClasses']!)?.toInt() ?? 0,
        'attended': numOrNull(v['attended']!)?.toInt() ?? 0,
      }, store.data!.attendance, Attendance.fromJson, (x) => x.id),
      onDelete: a == null
          ? null
          : () => deleteWithUndo(context, a.name,
              remove: () => store.remove('attendance', a.id, store.data!.attendance, (Attendance x) => x.id),
              restore: () => store.save('attendance', null, a.body, store.data!.attendance, Attendance.fromJson, (x) => x.id)));
}

class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final list = StoreScope.of(context).data!.attendance;
    return RefreshList(title: 'Attendance', children: [
      if (list.isEmpty) const EmptyHint('No subjects yet. Tap + to add one.'),
      for (final a in list)
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 4, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(a.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
                IconButton(
                    tooltip: 'Edit ${a.name}', onPressed: () => attendanceForm(context, a), icon: const Icon(Icons.edit_outlined, size: 20, color: textMuted)),
              ]),
              Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Text('${a.percentage}%',
                    style: mono.copyWith(
                        fontSize: 34,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1,
                        color: a.totalClasses == 0 ? textMuted : a.low ? danger : good)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('${a.attended}/${a.totalClasses} classes',
                      semanticsLabel: '${a.attended} of ${a.totalClasses} classes attended', style: mono.copyWith(fontSize: 13, color: textMuted)),
                ),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                if (a.low) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.warning_amber_rounded, size: 18, color: danger)),
                Expanded(child: Text(a.advice, style: TextStyle(color: a.low ? textPrimary : textMuted))),
              ]),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Row(children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      // The app's filled buttons are solid blue; three of them stacked here would shout
                      style: FilledButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.secondaryContainer, foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer),
                      onPressed: () => _mark(context, a, 'present'),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Present'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                        onPressed: () => _mark(context, a, 'absent'), icon: const Icon(Icons.close, size: 18), label: const Text('Absent')),
                  ),
                ]),
              ),
            ]),
          ),
        ),
    ]);
  }

  Future<void> _mark(BuildContext context, Attendance a, String status) async {
    final store = StoreScope.of(context);
    var counted = false;
    await attempt(context, () async => counted = await store.markAttendance(a.id, status));
    if (counted && context.mounted) showMessage(context, '${a.name}: marked $status', undo: () => store.undoMark(a.id, status));
  }
}
