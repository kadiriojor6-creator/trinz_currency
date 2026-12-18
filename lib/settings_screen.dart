import 'package:flutter/material.dart';

import 'api_service.dart';
import 'report_screen.dart';
import 'theme.dart';
import 'welcome_screen.dart';

Widget _infoTile(String label, String value) {
  return ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label, style: const TextStyle(fontSize: 12)),
    subtitle: SelectableText(value),
  );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _current = TextEditingController();
  final TextEditingController _next = TextEditingController();
  final TextEditingController _again = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _message;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _again.dispose();
    super.dispose();
  }

  void _logout() {
    ApiService.instance.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  Future<void> _logoutEverywhere() async {
    try {
      await ApiService.instance.logoutEverywhere();
      if (!mounted) return;
      _logout();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _change() async {
    final cur = _current.text;
    final next = _next.text;
    final again = _again.text;

    if (cur.isEmpty || next.isEmpty || again.isEmpty) {
      setState(() {
        _error = 'Please fill in every box.';
        _message = null;
      });
      return;
    }
    if (next != again) {
      setState(() {
        _error = 'The two new passwords are not the same.';
        _message = null;
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      await ApiService.instance.changePassword(
        currentPassword: cur,
        newPassword: next,
      );
      if (!mounted) return;
      _current.clear();
      _next.clear();
      _again.clear();
      setState(() {
        _busy = false;
        _message = 'Password changed. Press Log out, then log in again.';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Account settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _infoTile('Name', user.displayName),
                    _infoTile('Email', user.email),
                    _infoTile('Role', user.role),
                    _infoTile('User ID', user.id),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: TrinzColors.purple),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Change password',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _current,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Current password',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _next,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'New password',
                              helperText: '8 to 72 characters',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _again,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'New password again',
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _error!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ],
                          if (_message != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _message!,
                              style: const TextStyle(color: Colors.green),
                            ),
                          ],
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _busy ? null : _change,
                            child: _busy
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Change password'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: TrinzColors.gold),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Security: your password is stored only as a secure '
                        'hash. Your login lasts 24 hours and is kept in '
                        'memory only, so closing the page logs you out. '
                        'Email verification and two-factor authentication '
                        'are not built yet.',
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const ReportScreen()),
                      ),
                      child: const Text('Report a problem'),
                    ),
                    if (user.role == 'admin' || user.role == 'founder')
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ReportScreen(admin: true),
                          ),
                        ),
                        child: const Text('User reports (admin)'),
                      ),
                    const SizedBox(height: 24),
                    OutlinedButton(
                      onPressed: _logoutEverywhere,
                      child: const Text('Log out everywhere'),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _logout,
                      child: const Text('Log out'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}