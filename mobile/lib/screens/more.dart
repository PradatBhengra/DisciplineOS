import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../ui.dart';
import 'home.dart';

/// Courses and marks, plus logout.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _courseForm(BuildContext context, [Course? c]) {
    final store = StoreScope.of(context);
    showForm(context, c == null ? 'Add course' : 'Edit course', [
      Field('name', 'Name', initial: c?.name ?? '', required: true),
      Field('instructor', 'Instructor', initial: c?.instructor ?? ''),
      Field('credits', 'Credits', initial: c == null ? '' : '${c.credits}', type: FieldType.number),
    ], (v) => store.save('courses', c?.id, {
          'name': v['name'],
          'instructor': v['instructor'],
          'credits': numOrNull(v['credits']!) ?? 0,
        }, store.data!.courses, Course.fromJson, (x) => x.id),
        onDelete: c == null
            ? null
            : () => deleteWithUndo(context, c.name,
                remove: () => store.remove('courses', c.id, store.data!.courses, (Course x) => x.id),
                restore: () => store.save('courses', null, c.body, store.data!.courses, Course.fromJson, (x) => x.id)));
  }

  void _markForm(BuildContext context, [Mark? m]) {
    final store = StoreScope.of(context);
    showForm(context, m == null ? 'Add marks' : 'Edit marks', [
      Field('name', 'Subject', initial: m?.name ?? '', required: true),
      Field('maxMarks', 'Max marks', initial: m == null ? '' : '${m.maxMarks}', type: FieldType.number),
      for (final e in Mark.partNames.entries) Field(e.key, e.value, initial: m?.parts[e.key]?.toString() ?? '', type: FieldType.number),
    ], (v) => store.save('marks', m?.id, {
          'name': v['name'],
          'maxMarks': numOrNull(v['maxMarks']!) ?? 0,
          for (final k in Mark.partNames.keys) k: numOrNull(v[k]!),
        }, store.data!.marks, Mark.fromJson, (x) => x.id), // total and grade are computed by the server
        onDelete: m == null
            ? null
            : () => deleteWithUndo(context, m.name,
                remove: () => store.remove('marks', m.id, store.data!.marks, (Mark x) => x.id),
                restore: () => store.save('marks', null, m.body, store.data!.marks, Mark.fromJson, (x) => x.id)));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final d = store.data!;
    // Same name match the website uses to show attendance next to a course
    String att(String name) {
      final a = d.attendance.where((x) => x.name.toLowerCase() == name.toLowerCase() && x.totalClasses > 0);
      return a.isEmpty ? '' : ' · ${a.first.percentage}% attendance';
    }

    return RefreshList(title: 'More', children: [
      SectionTitle('Courses', trailing: TextButton.icon(onPressed: () => _courseForm(context), icon: const Icon(Icons.add), label: const Text('Add'))),
      if (d.courses.isEmpty)
        const EmptyHint('No courses yet.')
      else
        RowList([
          for (final c in d.courses)
            ListTile(
              title: Text(c.name),
              subtitle: Text([if (c.instructor.isNotEmpty) c.instructor, '${c.credits} credits'].join(' · ') + att(c.name)),
              onTap: () => _courseForm(context, c),
            ),
        ]),
      SectionTitle('Marks', trailing: TextButton.icon(onPressed: () => _markForm(context), icon: const Icon(Icons.add), label: const Text('Add'))),
      if (d.marks.isEmpty)
        const EmptyHint('No marks yet.')
      else
        RowList([
          for (final m in d.marks)
            ListTile(
              title: Text(m.name),
              subtitle: Text(m.parts.values.every((v) => v == null)
                  ? 'No marks entered yet'
                  : [for (final e in Mark.partNames.entries) if (m.parts[e.key] != null) '${e.value}: ${m.parts[e.key]}'].join(' · ')),
              onTap: () => _markForm(context, m),
              trailing: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Text('${m.total}/${m.maxMarks}', semanticsLabel: '${m.total} out of ${m.maxMarks}', style: mono.copyWith(fontSize: 15, color: textMuted)),
                const SizedBox(width: 12),
                Text(m.grade, semanticsLabel: 'grade ${m.grade}', style: mono.copyWith(fontSize: 28, fontWeight: FontWeight.w700, color: textPrimary)),
              ]),
            ),
        ]),
      if (d.courses.isNotEmpty || d.marks.isNotEmpty) const EmptyHint('Tap a course or subject to edit or delete it.'),
      const SizedBox(height: 8),
      Center(
        child: OutlinedButton.icon(
          onPressed: () async {
            if (await confirmLogout(context)) await store.logout();
          },
          icon: const Icon(Icons.logout),
          label: Text(store.userName.isEmpty ? 'Log out' : 'Log out (${store.userName})'),
        ),
      ),
    ]);
  }
}

Future<bool> confirmLogout(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Log out?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Log out')),
        ],
      ),
    ) ??
    false;
