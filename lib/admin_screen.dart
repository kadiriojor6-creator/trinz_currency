import 'package:flutter/material.dart';

import 'api_service.dart';
import 'format.dart';
import 'theme.dart';

const String _z = '\u0166';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  TreasuryInfo? _t;
  List<AuditItem> _audit = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final t = await ApiService.instance.treasury();
      final a = await ApiService.instance.audit();
      if (!mounted) return;
      setState(() {
        _t = t;
        _audit = a;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  Widget _row(String label, int micro) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text('$_z ${formatTzd(micro)}'),
        ],
      ),
    );
  }

  Widget _supplyCard(TreasuryInfo t) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        border: Border.all(color: TrinzColors.gold),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Treasury and supply',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          _row('Authorised supply', t.authorisedMicro),
          _row('Total issued', t.issuedMicro),
          _row('Total burned', t.burnedMicro),
          _row('Existing supply', t.existingMicro),
          _row('Held by the treasury', t.treasuryMicro),
          _row('Held by the founder', t.founderMicro),
          _row('Held by customers', t.customersMicro),
          _row('Held in escrow', t.escrowMicro),
          _row('In circulation', t.circulationMicro),
          const SizedBox(height: 8),
          const Text(
            'The founder wallet and the company treasury are separate. '
            'Authorised supply and issued supply are tracked separately. '
            'SIMULATED MONEY ONLY.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _auditTile(AuditItem it) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(it.action),
      subtitle: Text(
        '${it.actor}\n${formatDate(it.createdAt)}\n${it.details}',
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
      ),
      isThreeLine: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _t;
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (t == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error ?? 'Could not load.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _load, child: const Text('Try again')),
            ],
          ),
        ),
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _supplyCard(t),
                  _AdminForm(
                    title: 'Issue TZD (new TZD goes to the treasury)',
                    labels: const ['Amount (TZD)', 'Reason'],
                    button: 'Issue',
                    submit: (v) => ApiService.instance
                        .adminIssue(amountTzd: v[0], reason: v[1]),
                    onDone: _load,
                  ),
                  _AdminForm(
                    title: 'Burn TZD (from the treasury only)',
                    labels: const ['Amount (TZD)', 'Reason'],
                    button: 'Burn',
                    submit: (v) => ApiService.instance
                        .adminBurn(amountTzd: v[0], reason: v[1]),
                    onDone: _load,
                  ),
                  _AdminForm(
                    title: 'Set authorised supply',
                    labels: const ['New authorised supply (TZD)', 'Reason'],
                    button: 'Set authorised supply',
                    submit: (v) => ApiService.instance
                        .adminAuthorised(amountTzd: v[0], reason: v[1]),
                    onDone: _load,
                  ),
                  _AdminForm(
                    title: 'Send from the treasury to a user',
                    labels: const ['Receiver email', 'Amount (TZD)', 'Reason'],
                    button: 'Send from treasury',
                    submit: (v) => ApiService.instance.adminSend(
                      toEmail: v[0],
                      amountTzd: v[1],
                      reason: v[2],
                    ),
                    onDone: _load,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Audit log (last 50)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  for (final it in _audit) _auditTile(it),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: SafeArea(child: body),
    );
  }
}

class _AdminForm extends StatefulWidget {
  const _AdminForm({
    required this.title,
    required this.labels,
    required this.button,
    required this.submit,
    required this.onDone,
  });

  final String title;
  final List<String> labels;
  final String button;
  final Future<String> Function(List<String> values) submit;
  final Future<void> Function() onDone;

  @override
  State<_AdminForm> createState() => _AdminFormState();
}

class _AdminFormState extends State<_AdminForm> {
  late final List<TextEditingController> _c =
      widget.labels.map((_) => TextEditingController()).toList();
  bool _busy = false;
  String? _error;
  String? _message;

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _go() async {
    final values = _c.map((c) => c.text.trim()).toList();
    if (values.any((v) => v.isEmpty)) {
      setState(() {
        _error = 'Please fill in every box.';
        _message = null;
      });
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Please confirm'),
        content: Text(
          '${widget.title}\n\nThis is saved in the audit log and cannot '
          'be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (!mounted) return;

    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      final ref = await widget.submit(values);
      await widget.onDone();
      if (!mounted) return;
      for (final c in _c) {
        c.clear();
      }
      setState(() {
        _busy = false;
        _message = 'Done. Reference: $ref';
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
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: TrinzColors.purple),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < widget.labels.length; i++) ...[
            TextField(
              controller: _c[i],
              decoration: InputDecoration(labelText: widget.labels[i]),
            ),
            const SizedBox(height: 12),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _message!,
                style: const TextStyle(color: Colors.green),
              ),
            ),
          ElevatedButton(
            onPressed: _busy ? null : _go,
            child: Text(widget.button),
          ),
        ],
      ),
    );
  }
}