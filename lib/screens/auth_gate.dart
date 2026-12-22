import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'login_screen.dart';
import 'main_nav_screen.dart';

/// Shows the app only for a signed-in user with a saved profile.
/// Tasks, chats and materials all need a signed-in user.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.starting) return const _Loading();
    if (!auth.signedIn) return const LoginScreen();
    if (auth.user != null) return const MainNavScreen();
    if (auth.needsDetails) return const _CompleteProfileScreen();
    if (auth.busy) return const _Loading();

    // Signed in, but the profile could not be loaded or saved.
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                auth.error ?? 'Could not load your profile.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: auth.retry, child: const Text('Retry')),
              TextButton(
                onPressed: auth.signOut,
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

/// For accounts that exist in Auth but have no profile document yet.
class _CompleteProfileScreen extends StatefulWidget {
  const _CompleteProfileScreen();

  @override
  State<_CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<_CompleteProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _department = TextEditingController();
  final _level = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _department.dispose();
    _level.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await context
        .read<AuthProvider>()
        .complete(_name.text, _department.text, _level.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Complete your profile')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (label, c, limit) in [
                    ('Name', _name, 120),
                    ('Department', _department, 120),
                    ('Level', _level, 50),
                  ]) ...[
                    TextFormField(
                      controller: c,
                      decoration: InputDecoration(labelText: label),
                      validator: (v) =>
                          AuthProvider.validateText(v, limit: limit),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (auth.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        auth.error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  FilledButton(
                    onPressed: auth.busy ? null : _save,
                    child: const Text('Save'),
                  ),
                  TextButton(
                    onPressed: auth.busy ? null : auth.signOut,
                    child: const Text('Sign out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
