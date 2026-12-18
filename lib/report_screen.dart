import 'package:flutter/material.dart';

import 'api_service.dart';
import 'format.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, this.admin = false});

  final bool admin;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _reason = TextEditingController();
  final _note = TextEditingController();
  String _kind = 'account';
  String? _reference;
  String? _message;
  List<dynamic> _items = [];
  List<dynamic> _sends = [];
  bool _busy = false;

  String get _path => widget.admin ? '/admin/reports' : '/reports';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    _reason.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await ApiService.instance.request('GET', _path);
      final sends = widget.admin
          ? null
          : await ApiService.instance.request('GET', '/reports/my-sends');
      if (!mounted) return;
      setState(() {
        _items = data['items'] as List<dynamic>;
        _sends = (sends?['items'] as List<dynamic>?) ?? [];
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _message = e.message);
    }
  }

  Future<void> _post(Map<String, dynamic> body, String done) async {
    setState(() => _busy = true);
    try {
      await ApiService.instance.request('POST', _path, body);
      _message = done;
      _reason.clear();
      _note.clear();
      await _load();
    } on ApiException catch (e) {
      _message = e.message;
    }
    if (mounted) setState(() => _busy = false);
  }

  List<Widget> _form() => [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'account', label: Text('An account')),
            ButtonSegment(value: 'wrong_transfer', label: Text('Wrong transfer')),
          ],
          selected: {_kind},
          onSelectionChanged: (v) => setState(() => _kind = v.first),
        ),
        const SizedBox(height: 12),
        if (_kind == 'account')
          TextField(
            controller: _email,
            decoration: const InputDecoration(labelText: 'Email of the account'),
          )
        else
          DropdownMenu<String>(
            label: const Text('Which transfer?'),
            onSelected: (v) => _reference = v,
            dropdownMenuEntries: [
              for (final s in _sends)
                DropdownMenuEntry<String>(
                  value: s['reference'] as String,
                  label: '${formatTzd((s['amount_micro'] as num).toInt())} TZD '
                      'to ${s['receiver']} (${'${s['created_at']}'.substring(0, 10)})',
                ),
            ],
          ),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Your phone number'),
        ),
        TextField(
          controller: _reason,
          maxLength: 500,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Reason'),
        ),
        ElevatedButton(
          onPressed: _busy
              ? null
              : () => _post({
                    'kind': _kind,
                    'target': _kind == 'account' ? _email.text : _reference ?? '',
                    'phone': _phone.text.replaceAll(' ', ''),
                    'reason': _reason.text,
                  }, 'Report sent. An admin may contact you.'),
          child: const Text('Send report'),
        ),
      ];

  Widget _card(dynamic r) {
    final amount = r['amount_micro'] as num?;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              '#${r['id']} ${r['kind']} [${r['status']}]\n'
              'From: ${r['reporter']}  Phone: ${r['phone']}\n'
              '${amount == null ? 'Account: ${r['target']}' : 'Sent ${formatTzd(amount.toInt())} TZD to ${r['receiver']}'}\n'
              'Reason: ${r['reason']}\n'
              'Admin note: ${r['admin_note']}',
            ),
            if (widget.admin)
              Wrap(
                children: [
                  for (final s in ['in_progress', 'resolved', 'rejected'])
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => _post(
                                {'id': r['id'], 'status': s, 'note': _note.text},
                                'Report updated.',
                              ),
                      child: Text(s),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.admin ? 'User reports' : 'Report a problem'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (!widget.admin) ..._form(),
          if (widget.admin)
            TextField(
              controller: _note,
              decoration: const InputDecoration(
                labelText: 'Note (write it first, then press a status)',
              ),
            ),
          if (_message != null) Text(_message!),
          const SizedBox(height: 16),
          for (final r in _items) _card(r),
        ],
      ),
    );
  }
}