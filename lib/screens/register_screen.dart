import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

import 'package:flutter/material.dart';
import '../models/user_model.dart';
import 'profile_screen.dart';

enum _NextStep { edit, login, profile }

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirmation = true;
  bool _submitted = false;
  String _name = '';
  String _email = '';
  String _department = '';
  String _level = '';

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email.';
    if (!RegExp(r'^[^@\s]+@[^@\s.]+(?:\.[^@\s.]+)+$').hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter a password.';
    if (value.length < 6) return 'Use at least 6 characters.';
    return null;
  }

  String? _confirmPassword(String? value) {
    if (value == null || value.isEmpty) return 'Confirm your password.';
    if (value != _password.text) return 'Passwords do not match.';
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);
    final form = _formKey.currentState!;
    final errors = form.validateGranularly();
    if (errors.isNotEmpty) {
      // On small screens the first error may be above the submit button.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !errors.first.mounted) return;
        Scrollable.ensureVisible(
          errors.first.context,
          duration: const Duration(milliseconds: 220),
          alignment: 0.15,
        );
      });
      return;
    }
    form.save();

    final cloud = context.read<AuthProvider?>();
    if (cloud != null) {
      if (cloud.busy) return;
      final route = ModalRoute.of(context);
      await cloud.register(
        email: _email,
        password: _password.text,
        name: _name,
        department: _department,
        level: _level,
      );
      if (mounted && cloud.signedIn && route?.isCurrent == true) {
        Navigator.pop(context);
      }
      return;
    }

    // Preview only. No data is sent to a server or written to disk.
    final next = await showDialog<_NextStep>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('Profile preview'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_name, style: Theme.of(context).textTheme.titleMedium),
            Text(_email),
            const SizedBox(height: 12),
            Text(_department),
            Text(_level),
            const Divider(height: 32),
            const Text(
              'Your details passed validation. No account was created.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, _NextStep.edit),
            child: const Text('Edit details'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, _NextStep.login),
            child: const Text('Back to sign in'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, _NextStep.profile),
            child: const Text('Open profile'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (next == _NextStep.profile) {
      final user = UserModel(
        uid: 'preview',
        name: _name,
        email: _email,
        department: _department,
        level: _level,
      );
      Navigator.of(context)
          .pushReplacement<String, String>(ProfileScreen.preview(user));
    } else if (next == _NextStep.login) {
      // Pass back only the email. Never pass the password between screens.
      Navigator.pop(context, _email);
    }
  }

  Widget _passwordField({required bool confirm}) {
    final hidden = confirm ? _hideConfirmation : _hidePassword;
    final label = confirm ? 'confirmation' : 'password';
    return TextFormField(
      controller: confirm ? null : _password,
      obscureText: hidden,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: confirm ? TextInputAction.done : TextInputAction.next,
      onFieldSubmitted: confirm ? (_) => _submit() : null,
      validator: confirm ? _confirmPassword : _validatePassword,
      decoration: InputDecoration(
        labelText: confirm ? 'Confirm password' : 'Password',
        helperText: confirm ? null : 'At least 6 characters',
        errorMaxLines: 2,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: hidden ? 'Show $label' : 'Hide $label',
          icon: Icon(
            hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() {
            if (confirm) {
              _hideConfirmation = !_hideConfirmation;
            } else {
              _hidePassword = !_hidePassword;
            }
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cloud = context.watch<AuthProvider?>();
    final busy = cloud?.busy ?? false;
    final colors = Theme.of(context).colorScheme;
    const gap = SizedBox(height: 16);
    return Scaffold(
      backgroundColor: const Color(0xFFEEF2FF),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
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
                    horizontal: 22,
                    vertical: 24,
                  ),
                  child: Form(
                    key: _formKey,
                    autovalidateMode: _submitted
                        ? AutovalidateMode.onUserInteraction
                        : AutovalidateMode.disabled,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            IconButton.filledTonal(
                              tooltip: 'Back',
                              icon: const Icon(Icons.arrow_back),
                              onPressed: busy
                                  ? null
                                  : () => Navigator.pop(context),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Student Companion',
                                style: TextStyle(
                                  color: colors.primary,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        gap,
                        const Text(
                          'Create your account',
                          style: TextStyle(
                            color: Color(0xFF142D3B),
                            fontSize: 27,
                            height: 1.2,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          cloud == null
                              ? 'Preview only. Use sample details.'
                              : 'Create a student account with your email.',
                          style: const TextStyle(color: Color(0xFF536773)),
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'Full name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          keyboardType: TextInputType.name,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          validator: (v) => AuthProvider.validateText(
                            v,
                            limit: 120,
                            empty: 'Enter your full name.',
                          ),
                          onSaved: (v) => _name = v!.trim(),
                        ),
                        gap,
                        TextFormField(
                          initialValue: widget.initialEmail,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.mail_outline),
                            errorMaxLines: 2,
                          ),
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          validator: _validateEmail,
                          onSaved: (v) => _email = v!.trim(),
                        ),
                        gap,
                        TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'Department',
                            hintText: 'e.g. Computer Science',
                            prefixIcon: Icon(Icons.apartment_outlined),
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (v) => AuthProvider.validateText(
                            v,
                            limit: 120,
                            empty: 'Enter your department.',
                          ),
                          onSaved: (v) => _department = v!.trim(),
                        ),
                        gap,
                        TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'Academic level',
                            hintText: 'e.g. Level 3',
                            prefixIcon: Icon(Icons.school_outlined),
                            errorMaxLines: 2,
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (v) => AuthProvider.validateText(
                            v,
                            limit: 50,
                            empty: 'Enter your academic level.',
                          ),
                          onSaved: (v) => _level = v!.trim(),
                        ),
                        gap,
                        _passwordField(confirm: false),
                        gap,
                        _passwordField(confirm: true),
                        const SizedBox(height: 22),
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
                            minimumSize: const Size(0, 52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: busy ? null : _submit,
                          child: const Text(
                            'Create account',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: busy ? null : () => Navigator.pop(context),
                          child: const Text(
                            'Already have an account? Sign in',
                            textAlign: TextAlign.center,
                          ),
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
