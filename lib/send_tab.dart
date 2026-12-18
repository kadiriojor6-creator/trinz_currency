import 'dart:math';

import 'package:flutter/material.dart';

import 'api_service.dart';
import 'format.dart';
import 'theme.dart';

class SendTab extends StatefulWidget {
  const SendTab({
    super.key,
    required this.balanceMicro,
    required this.onSent,
  });

  final int balanceMicro;
  final Future<void> Function() onSent;

  @override
  State<SendTab> createState() => _SendTabState();
}

class _SendTabState extends State<SendTab> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _note = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _success;
  String? _key;
  String? _keyFor;

  @override
  void dispose() {
    _email.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final amount = _amount.text.trim();
    final note = _note.text.trim();

    if (email.isEmpty || amount.isEmpty) {
      setState(() {
        _error = 'Enter the email and the amount.';
        _success = null;
      });
      return;
    }

    if (_busy) return;
    setState(() => _busy = true);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm sending'),
        content: Text('Send ŦZ $amount to $email?\nThis cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (ok != true) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    if (!mounted) return;

    setState(() {
      _busy = true;
      _error = null;
      _success = null;
    });

    try {
      final signature = '$email|$amount|$note';
      if (_key == null || _keyFor != signature) {
        final random = Random.secure();
        _key = List.generate(
          16,
          (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join();
        _keyFor = signature;
      }
      final ref = await ApiService.instance.send(
        toEmail: email,
        amountTzd: amount,
        note: note,
        requestKey: _key!,
      );
      await widget.onSent();
      if (!mounted) return;
      _email.clear();
      _amount.clear();
      _note.clear();
      _key = null;
      setState(() {
        _busy = false;
        _success = 'Sent. Transaction ID: $ref';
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Available: ŦZ ${formatTzd(widget.balanceMicro)}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: TrinzColors.darkBlue,
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Receiver address (TZ...) or email',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Amount (TZD)',
                  helperText: 'Up to 6 decimal places',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _note,
                maxLength: 140,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ],
              if (_success != null) ...[
                const SizedBox(height: 8),
                Text(
                  _success!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.green),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Send TZD'),
              ),
              const SizedBox(height: 16),
              const Text(
                'SIMULATED MONEY ONLY.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}