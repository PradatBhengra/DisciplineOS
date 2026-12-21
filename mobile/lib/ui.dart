import 'package:material_ui/material_ui.dart';

import 'store.dart';

// Same personality as the website: dark, blue accent, █░ text progress bars.
const bgMain = Color(0xFF111111);
const bgCard = Color(0xFF1C1C1C);
const borderColor = Color(0xFF2E2E2E);
const accent = Color(0xFF3B82F6);
const danger = Color(0xFFEF4444);
const good = Color(0xFF22C55E);
const textMuted = Color(0xFF999999);

final appTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark, surface: bgMain),
  scaffoldBackgroundColor: bgMain,
  cardTheme: const CardThemeData(
    color: bgCard,
    elevation: 0,
    margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10)), side: BorderSide(color: borderColor)),
  ),
  appBarTheme: const AppBarTheme(backgroundColor: bgMain, centerTitle: false),
);

/// Gives every screen the one [AppStore] and rebuilds them when it changes.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child}) : super(notifier: store);
  static AppStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

class AsciiBar extends StatelessWidget {
  const AsciiBar(this.pct, {super.key});
  final int pct;
  @override
  Widget build(BuildContext context) {
    final filled = (pct.clamp(0, 100) / 10).round();
    return Semantics(
      label: '$pct percent',
      excludeSemantics: true,
      child: Text.rich(TextSpan(style: const TextStyle(fontFamily: 'monospace', letterSpacing: 1), children: [
        TextSpan(text: '█' * filled, style: const TextStyle(color: Colors.white)),
        TextSpan(text: '░' * (10 - filled), style: const TextStyle(color: textMuted)),
      ])),
    );
  }
}

void showMessage(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), backgroundColor: error ? danger : null));
}

/// Runs [action]; shows its error instead of crashing.
Future<bool> attempt(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } catch (e) {
    if (context.mounted) showMessage(context, e.toString(), error: true);
    return false;
  }
}

Future<bool> confirmDelete(BuildContext context, String what) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Delete $what?'),
        content: const Text("This can't be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: danger), onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    ) ??
    false;

enum FieldType { text, number, date }

class Field {
  const Field(this.key, this.label, {this.initial = '', this.type = FieldType.text, this.required = false});
  final String key, label, initial;
  final FieldType type;
  final bool required;
}

/// A simple add/edit form. [onSave] gets the raw text values; the dialog closes only if it succeeds.
Future<void> showForm(BuildContext context, String title, List<Field> fields, Future<void> Function(Map<String, String>) onSave) =>
    showDialog(context: context, builder: (_) => _FormDialog(title, fields, onSave));

class _FormDialog extends StatefulWidget {
  const _FormDialog(this.title, this.fields, this.onSave);
  final String title;
  final List<Field> fields;
  final Future<void> Function(Map<String, String>) onSave;
  @override
  State<_FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<_FormDialog> {
  late final ctrls = {for (final f in widget.fields) f.key: TextEditingController(text: f.initial)};
  final _form = GlobalKey<FormState>();
  bool saving = false;

  @override
  void dispose() {
    for (final c in ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController c) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
        context: context, initialDate: DateTime.tryParse(c.text) ?? now, firstDate: DateTime(now.year - 2), lastDate: DateTime(now.year + 3));
    if (picked != null) c.text = picked.toIso8601String().substring(0, 10);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => saving = true);
    final ok = await attempt(context, () => widget.onSave({for (final e in ctrls.entries) e.key: e.value.text.trim()}));
    if (!mounted) return;
    ok ? Navigator.pop(context) : setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final f in widget.fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextFormField(
                    controller: ctrls[f.key],
                    decoration: InputDecoration(
                      labelText: f.label,
                      suffixIcon: f.type == FieldType.date ? const Icon(Icons.calendar_today, size: 18) : null,
                    ),
                    keyboardType: f.type == FieldType.number ? const TextInputType.numberWithOptions(decimal: true) : null,
                    readOnly: f.type == FieldType.date,
                    onTap: f.type == FieldType.date ? () => _pickDate(ctrls[f.key]!) : null,
                    validator: (v) {
                      if (f.required && (v == null || v.trim().isEmpty)) return '${f.label} is required';
                      if (f.type == FieldType.number && v != null && v.trim().isNotEmpty && num.tryParse(v.trim()) == null) return 'Enter a number';
                      return null;
                    },
                  ),
                ),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: saving ? null : _save, child: Text(saving ? 'Saving…' : 'Save')),
        ],
      );
}

/// Empty text becomes null, anything else a number (forms already validated it).
num? numOrNull(String s) => s.isEmpty ? null : num.parse(s);

class EmptyHint extends StatelessWidget {
  const EmptyHint(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.all(24), child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: textMuted)));
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
        child: Row(children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium)),
          ?trailing,
        ]),
      );
}
