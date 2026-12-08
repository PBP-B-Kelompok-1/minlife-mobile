import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'package:minlife_mobile/app/api/api_client.dart' show ApiClient;
import 'package:minlife_mobile/app/ui/base_page.dart';

import '../user_services/users_api.dart';
import '../user_ui/ui_helpers.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _username = TextEditingController();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password1 = TextEditingController();
  final _password2 = TextEditingController();

  Map<String, dynamic> _errors = {};
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [
      _username,
      _firstName,
      _lastName,
      _email,
      _password1,
      _password2,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Error text Django sent for one field, or null.
  String? _fieldError(String name) {
    final value = _errors[name];
    return value is List && value.isNotEmpty ? value.join('\n') : null;
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _errors = {};
    });
    final api = UsersApi(
      context.read<CookieRequest>(),
      context.read<ApiClient>(),
    );
    try {
      await api.register(
        username: _username.text.trim(),
        password1: _password1.text,
        password2: _password2.text,
        email: _email.text.trim(),
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
      );
      if (!mounted) return;
      showSnack(context, 'Account successfully made! Please login.');
      context.goNamed('login');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errors = e.errors);
      if (e.errors.isEmpty) showSnack(context, e.message);
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Create your account',
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Join the community and share a more intentional life.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _username,
                      decoration: InputDecoration(
                        labelText: 'Username',
                        errorText: _fieldError('username'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final fields = [
                          TextField(
                            controller: _firstName,
                            decoration: InputDecoration(
                              labelText: 'First name',
                              errorText: _fieldError('first_name'),
                            ),
                          ),
                          TextField(
                            controller: _lastName,
                            decoration: InputDecoration(
                              labelText: 'Last name',
                              errorText: _fieldError('last_name'),
                            ),
                          ),
                        ];
                        return constraints.maxWidth < 440
                            ? Column(
                                children: [
                                  fields[0],
                                  const SizedBox(height: 16),
                                  fields[1],
                                ],
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: fields[0]),
                                  const SizedBox(width: 12),
                                  Expanded(child: fields[1]),
                                ],
                              );
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Email (optional)',
                        errorText: _fieldError('email'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _password1,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        errorText: _fieldError('password1'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _password2,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Confirm password',
                        errorText: _fieldError('password2'),
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Text(
                        _busy ? 'Creating account...' : 'Create account',
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.goNamed('login'),
                      child: const Text('Already have an account? Login'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
