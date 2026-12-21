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
        }, store.data!.courses, Course.fromJson, (x) => x.id));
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
        }, store.data!.marks, Mark.fromJson, (x) => x.id)); // total and grade are computed by the server
  }

  Future<void> _delete<T>(BuildContext context, String resource, String id, String name, List<T> list, String Function(T) idOf) async {
    if (await confirmDelete(context, '"$name"') && context.mounted) {
      await attempt(context, () => StoreScope.of(context).remove(resource, id, list, idOf));
    }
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
      Card(
        child: d.courses.isEmpty
            ? const EmptyHint('No courses yet.')
            : Column(children: [
                for (final c in d.courses)
                  ListTile(
                    title: Text(c.name),
                    subtitle: Text([if (c.instructor.isNotEmpty) c.instructor, '${c.credits} credits'].join(' · ') + att(c.name)),
                    onTap: () => _courseForm(context, c),
                    trailing: IconButton(
                        tooltip: 'Delete course',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _delete(context, 'courses', c.id, c.name, d.courses, (Course x) => x.id)),
                  ),
              ]),
      ),
      SectionTitle('Marks', trailing: TextButton.icon(onPressed: () => _markForm(context), icon: const Icon(Icons.add), label: const Text('Add'))),
      Card(
        child: d.marks.isEmpty
            ? const EmptyHint('No marks yet.')
            : Column(children: [
                for (final m in d.marks)
                  ListTile(
                    title: Text(m.name),
                    subtitle: Text(Mark.partNames.entries.map((e) => '${e.value}: ${m.parts[e.key] ?? '-'}').join(' · ')),
                    isThreeLine: true,
                    onTap: () => _markForm(context, m),
                    trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(m.grade, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text('${m.total}/${m.maxMarks}', style: const TextStyle(color: textMuted)),
                    ]),
                    onLongPress: () => _delete(context, 'marks', m.id, m.name, d.marks, (Mark x) => x.id),
                  ),
              ]),
      ),
      if (d.marks.isNotEmpty) const Padding(padding: EdgeInsets.fromLTRB(20, 4, 20, 0), child: Text('Long-press a subject to delete it.', style: TextStyle(color: textMuted))),
      const SizedBox(height: 24),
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
