import 'package:material_ui/material_ui.dart';

import 'store.dart';

// The website's look (client/style.css): dark, blue accent, DM Sans, monospace numbers, █░ bars.
const bgMain = Color(0xFF111111);
const bgBar = Color(0xFF161616);
const bgCard = Color(0xFF1C1C1C);
const bgRaised = Color(0xFF262626);
const borderColor = Color(0xFF2E2E2E);
const textPrimary = Color(0xFFEEEEEE);
const textMuted = Color(0xFF999999);
const accent = Color(0xFF3B82F6);
const danger = Color(0xFFEF4444);
const good = Color(0xFF22C55E);
// One step darker than accent and danger, so white text on them is readable
const accentFill = Color(0xFF2563EB);
const dangerFill = Color(0xFFDC2626);

/// For numbers, dates, bars and section labels. Everything else is DM Sans.
const mono = TextStyle(fontFamily: 'JetBrainsMono');

const _buttonText = TextStyle(fontFamily: 'DMSans', fontSize: 15, fontWeight: FontWeight.w600);
const _buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10)));
const _buttonSize = Size(64, 48);

OutlineInputBorder _inputBorder(Color c, [double width = 1]) =>
    OutlineInputBorder(borderRadius: const BorderRadius.all(Radius.circular(10)), borderSide: BorderSide(color: c, width: width));

final _selectedDay = WidgetStateProperty.resolveWith<Color?>((s) => s.contains(WidgetState.selected) ? accentFill : null);

final appTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  fontFamily: 'DMSans',
  // Material spaces letters out for Roboto; DM Sans is already open
  textTheme: const TextTheme(bodyLarge: TextStyle(letterSpacing: 0), bodyMedium: TextStyle(letterSpacing: 0), titleMedium: TextStyle(letterSpacing: 0)),
  colorScheme: const ColorScheme.dark(
    primary: accent,
    onPrimary: Colors.white,
    secondary: accent,
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFF1B2A41),
    onSecondaryContainer: Color(0xFF93C5FD),
    surface: bgMain,
    onSurface: textPrimary,
    onSurfaceVariant: textMuted,
    surfaceContainerLowest: bgMain,
    surfaceContainerLow: bgCard,
    surfaceContainer: bgCard,
    surfaceContainerHigh: bgCard,
    surfaceContainerHighest: bgRaised,
    outline: Color(0xFF666666),
    outlineVariant: borderColor,
    error: danger,
    onError: Colors.white,
  ),
  scaffoldBackgroundColor: bgMain,
  cardTheme: const CardThemeData(
    color: bgCard,
    elevation: 0,
    margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10)), side: BorderSide(color: borderColor)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
        backgroundColor: accentFill, foregroundColor: Colors.white, textStyle: _buttonText, shape: _buttonShape, minimumSize: _buttonSize),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
        foregroundColor: textPrimary,
        textStyle: _buttonText,
        shape: _buttonShape,
        minimumSize: _buttonSize,
        side: const BorderSide(color: Color(0xFF444444))),
  ),
  textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: _buttonText, shape: _buttonShape, minimumSize: _buttonSize)),
  floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: accentFill, foregroundColor: Colors.white),
  segmentedButtonTheme: SegmentedButtonThemeData(
    style: SegmentedButton.styleFrom(
        foregroundColor: textMuted,
        selectedForegroundColor: textPrimary,
        selectedBackgroundColor: bgRaised,
        textStyle: _buttonText,
        shape: _buttonShape,
        side: const BorderSide(color: borderColor)),
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: bgBar,
    indicatorColor: Colors.transparent,
    iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? accent : textMuted)),
    labelTextStyle: WidgetStateProperty.resolveWith((s) {
      final on = s.contains(WidgetState.selected);
      return TextStyle(fontFamily: 'DMSans', fontSize: 12, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: on ? accent : textMuted);
    }),
  ),
  inputDecorationTheme: InputDecorationThemeData(
    filled: true,
    fillColor: bgRaised,
    border: _inputBorder(borderColor),
    enabledBorder: _inputBorder(borderColor),
    focusedBorder: _inputBorder(accent, 2),
    errorBorder: _inputBorder(danger),
    focusedErrorBorder: _inputBorder(danger, 2),
  ),
  dialogTheme: const DialogThemeData(
    backgroundColor: bgCard,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14)), side: BorderSide(color: borderColor)),
  ),
  datePickerTheme: DatePickerThemeData(dayBackgroundColor: _selectedDay, todayBackgroundColor: _selectedDay),
  snackBarTheme: const SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: bgRaised,
    contentTextStyle: TextStyle(fontFamily: 'DMSans', fontSize: 15, color: textPrimary),
    actionTextColor: Color(0xFF93C5FD),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10)), side: BorderSide(color: Color(0xFF444444))),
  ),
  checkboxTheme: const CheckboxThemeData(side: BorderSide(color: textMuted, width: 1.5)),
  dividerTheme: const DividerThemeData(color: borderColor, space: 1),
  textSelectionTheme: const TextSelectionThemeData(cursorColor: accent, selectionColor: Color(0x663B82F6), selectionHandleColor: accent),
);

/// Gives every screen the one [AppStore] and rebuilds them when it changes.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child}) : super(notifier: store);
  static AppStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

/// One █ per thing done, one ░ per thing left.
class AsciiBar extends StatelessWidget {
  const AsciiBar(this.done, this.total, {super.key, this.color = textPrimary, this.size = 14});
  final int done, total;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Text.rich(TextSpan(style: mono.copyWith(fontSize: size, letterSpacing: 2), children: [
          TextSpan(text: '█' * done, style: TextStyle(color: color)),
          TextSpan(text: '░' * (total - done), style: const TextStyle(color: textMuted)),
        ])),
      );
}

/// A short message at the bottom. With [undo], it also gets an Undo button.
void showMessage(BuildContext context, String msg, {bool error = false, Future<void> Function()? undo}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg, style: error ? const TextStyle(color: Colors.white) : null),
      backgroundColor: error ? dangerFill : null,
      persist: false,
      duration: Duration(seconds: undo == null ? 4 : 6),
      action: undo == null ? null : SnackBarAction(label: 'Undo', onPressed: () => attempt(context, undo)),
    ));
}

/// Deletes a record straight away and offers Undo, which creates it again.
Future<void> deleteWithUndo(BuildContext context, String name, {required Future<void> Function() remove, required Future<void> Function() restore}) async {
  if (await attempt(context, remove) && context.mounted) showMessage(context, 'Deleted "$name"', undo: restore);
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
          FilledButton(style: FilledButton.styleFrom(backgroundColor: dangerFill), onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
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
/// Every record is deleted the same way: open it, then Delete ([onDelete]).
Future<void> showForm(BuildContext context, String title, List<Field> fields, Future<void> Function(Map<String, String>) onSave,
        {VoidCallback? onDelete}) =>
    showDialog(context: context, builder: (_) => _FormDialog(title, fields, onSave, onDelete));

class _FormDialog extends StatefulWidget {
  const _FormDialog(this.title, this.fields, this.onSave, this.onDelete);
  final String title;
  final List<Field> fields;
  final Future<void> Function(Map<String, String>) onSave;
  final VoidCallback? onDelete;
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
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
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
        actionsAlignment: widget.onDelete == null ? MainAxisAlignment.end : MainAxisAlignment.spaceBetween,
        actions: [
          if (widget.onDelete != null)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: danger),
              onPressed: saving
                  ? null
                  : () {
                      Navigator.pop(context);
                      widget.onDelete!();
                    },
              child: const Text('Delete'),
            ),
          Row(mainAxisSize: MainAxisSize.min, children: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
            const SizedBox(width: 8),
            FilledButton(onPressed: saving ? null : _save, child: Text(saving ? 'Saving…' : 'Save')),
          ]),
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
        padding: const EdgeInsets.fromLTRB(16, 24, 8, 4),
        child: Row(children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(text.toUpperCase(),
                  semanticsLabel: text, style: mono.copyWith(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1, color: textMuted)),
            ),
          ),
          ?trailing,
        ]),
      );
}

/// Rows with a hairline between them. Lists sit on the page; only things with their own controls get a card.
class RowList extends StatelessWidget {
  const RowList(this.rows, {super.key});
  final List<Widget> rows;
  @override
  Widget build(BuildContext context) => Column(children: [
        for (final (i, row) in rows.indexed) ...[if (i > 0) const Divider(indent: 16, endIndent: 16), row],
      ]);
}
