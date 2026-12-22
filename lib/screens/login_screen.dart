import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

import 'package:flutter/material.dart';

import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _hidePassword = true;
  bool _validPreview = false;

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email.';
    if (!RegExp(r'^[^@\s]+@[^@\s.]+(?:\.[^@\s.]+)+$').hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _openRegistration() async {
    FocusScope.of(context).unfocus();
    final previousEmail = _email.text.trim();
    _formKey.currentState!.reset();
    _password.clear();
    _email.text = previousEmail;
    setState(() {
      _hidePassword = true;
      _validPreview = false;
    });
    final email = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => RegisterScreen(initialEmail: previousEmail),
      ),
    );
    if (!mounted || email == null) return;
    _email.text = email;
  }

  void _submit() {
    final valid = _formKey.currentState!.validate();
    if (valid) FocusScope.of(context).unfocus();
    final cloud = context.read<AuthProvider?>();
    if (cloud != null) {
      if (valid && !cloud.busy) cloud.login(_email.text, _password.text);
      return;
    }
    setState(() => _validPreview = valid);
  }

  @override
  Widget build(BuildContext context) {
    final cloud = context.watch<AuthProvider?>();
    final busy = cloud?.busy ?? false;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFFEEF2FF),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 428),
              child: Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: Color(0xFFE0F2FE)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 32,
                  ),
                  child: Form(
                    key: _formKey,
                    onChanged: () {
                      if (_validPreview) {
                        setState(() => _validPreview = false);
                      }
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: const Color(0xFFE0F2FE),
                              foregroundColor: const Color(0xFF56CCF2),
                              child: const Icon(Icons.school_outlined),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Student Companion',
                                style: const TextStyle(
                                  color: Color(0xFF6C63FF),
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        const Text(
                          'Welcome back',
                          style: TextStyle(
                            fontSize: 30,
                            height: 1.15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF232946),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          cloud == null
                              ? 'Preview only. Use sample details.'
                              : 'Sign in to your student account.',
                          style: const TextStyle(
                            color: Color(0xFF666B8A),
                          ),
                        ),
                        const SizedBox(height: 26),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            hintText: 'student@example.com',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                          validator: _validateEmail,
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: _password,
                          obscureText: _hidePassword,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _hidePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(
                                () => _hidePassword = !_hidePassword,
                              ),
                            ),
                          ),
                          validator: (value) =>
                              value == null || value.isEmpty
                                  ? 'Enter your password.'
                                  : null,
                        ),
                        const SizedBox(height: 24),
                        if (busy) const LinearProgressIndicator(),
                        if (cloud?.error != null && !busy)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              cloud!.error!,
                              style: TextStyle(color: colors.error),
                            ),
                          ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF6C63FF),
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: busy ? null : _submit,
                          child: const Text(
                            'Sign in',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                        if (_validPreview) ...[
                          const SizedBox(height: 16),
                          const Text(
                            'Form valid. No sign-in was attempted.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF6C63FF),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF56CCF2),
                          ),
                          onPressed: busy ? null : _openRegistration,
                          child: const Text('Create an account'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}