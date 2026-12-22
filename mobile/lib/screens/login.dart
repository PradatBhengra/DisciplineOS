import 'package:material_ui/material_ui.dart';

import '../ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final name = TextEditingController(), email = TextEditingController(), password = TextEditingController();
  bool registering = false, busy = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (email.text.trim().isEmpty || password.text.isEmpty || (registering && name.text.trim().isEmpty)) {
      showMessage(context, 'Fill in every field', error: true);
      return;
    }
    setState(() => busy = true);
    final store = StoreScope.of(context);
    await attempt(context, () => registering ? store.register(name.text, email.text, password.text) : store.login(email.text, password.text));
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: AutofillGroup(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('Discipline OS', style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -1)),
                  const SizedBox(height: 4),
                  const Text('A system for students who want control, not motivation', style: TextStyle(color: textMuted, fontSize: 16)),
                  const SizedBox(height: 32),
                  if (registering) ...[
                    TextField(controller: name, decoration: const InputDecoration(labelText: 'Name'), autofillHints: const [AutofillHints.name]),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                      controller: email,
                      decoration: const InputDecoration(labelText: 'Email'),
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email]),
                  const SizedBox(height: 12),
                  TextField(
                      controller: password,
                      decoration: const InputDecoration(labelText: 'Password'),
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => _submit()),
                  const SizedBox(height: 24),
                  FilledButton(
                      onPressed: busy ? null : _submit,
                      child: Text(busy ? 'Waking up the server…' : (registering ? 'Create account' : 'Log in'))),
                  if (busy)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('The free server can take up to a minute to wake up.', textAlign: TextAlign.center, style: TextStyle(color: textMuted)),
                    ),
                  TextButton(
                      onPressed: busy ? null : () => setState(() => registering = !registering),
                      child: Text(registering ? 'I already have an account' : 'Create an account')),
                ]),
              ),
            ),
          ),
        ),
      );
}
