import 'package:flutter/material.dart';

import 'api_service.dart';
import 'email_screens.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.isRegister, this.notice});

  final bool isRegister;
  final String? notice;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    final name = _name.text.trim();

    if (email.isEmpty ||
        password.isEmpty ||
        (widget.isRegister && name.isEmpty)) {
      setState(() => _error = 'Please fill in every box.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (widget.isRegister) {
        final data = await ApiService.instance.request('POST', '/register', {
          'email': email,
          'password': password,
          'display_name': name,
        });
        if (!mounted) return;
        setState(() => _busy = false);
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => VerifyEmailScreen(
              email: email,
              sent: data['email_sent'] == true,
            ),
          ),
        );
        return;
      }
      final user = await ApiService.instance.login(
        email: email,
        password: password,
      );
      if (!mounted) return;
      await Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => HomeScreen(user: user)),
        (route) => false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.message.startsWith('Please verify your email')) {
        setState(() => _busy = false);
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => VerifyEmailScreen(
              email: email,
              sent: false,
              sendNow: true,
            ),
          ),
        );
        return;
      }
      setState(() {
        _error = e.message;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Something went wrong. Please try again.';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isRegister ? 'Create account' : 'Log in';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Simulated money only. Test version.',
                    textAlign: TextAlign.center,
                  ),
                  if (widget.notice != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      widget.notice!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.green),
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (widget.isRegister) ...[
                    TextField(
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Your name'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) {
                      if (!_busy) _submit();
                    },
                    decoration: InputDecoration(
                      labelText: 'Password',
                      helperText:
                          widget.isRegister ? '8 to 72 characters' : null,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(title),
                  ),
                  if (!widget.isRegister) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ForgotPasswordScreen(
                                    email: _email.text.trim(),
                                  ),
                                ),
                              ),
                      child: const Text('Forgot password?'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}