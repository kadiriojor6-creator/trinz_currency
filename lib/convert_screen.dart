import 'package:flutter/material.dart';

import 'api_service.dart';

class ConvertScreen extends StatefulWidget {
  const ConvertScreen({super.key});

  @override
  State<ConvertScreen> createState() => _ConvertScreenState();
}

class _ConvertScreenState extends State<ConvertScreen> {
  final TextEditingController _amount = TextEditingController();
  List<dynamic> _currencies = [];
  List<dynamic> _balances = [];
  String? _code;
  String? _message;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rates = await ApiService.instance.rates();
      final balances = await ApiService.instance.simBalances();
      if (!mounted) return;
      setState(() {
        _currencies = (rates['currencies'] as List<dynamic>)
            .where((c) => c['micro_per_usd'] != null && c['code'] != 'NGN')
            .toList();
        _balances = balances;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _message = e.message);
    }
  }

  Future<void> _convert(bool back) async {
    final code = _code;
    final amount = _amount.text.trim();
    if (code == null || amount.isEmpty) {
      setState(() => _message = 'Choose a currency and enter an amount.');
      return;
    }
    setState(() => _busy = true);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Please confirm (SIMULATED)'),
        content: Text(
          back ? 'Convert $amount $code to TZD?' : 'Convert $amount TZD to $code?',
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
    if (ok == true) {
      try {
        await ApiService.instance.simConvert(code, amount, back);
        _amount.clear();
        _message = 'Simulated conversion done. No real money moved.';
        await _load();
      } on ApiException catch (e) {
        _message = e.message;
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Convert (SIMULATED)')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('SIMULATED, indicative, not official. Not real money.'),
          const SizedBox(height: 12),
          DropdownMenu<String>(
            label: const Text('Currency'),
            enableFilter: true,
            requestFocusOnTap: true,
            menuHeight: 300,
            onSelected: (v) => _code = v,
            dropdownMenuEntries: [
              for (final c in _currencies)
                DropdownMenuEntry<String>(
                  value: c['code'] as String,
                  label: '${c['code']} ${c['name']}',
                ),
            ],
          ),
          TextField(
            controller: _amount,
            decoration: const InputDecoration(labelText: 'Amount'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _busy ? null : () => _convert(false),
            child: const Text('TZD to currency (amount is TZD)'),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _busy ? null : () => _convert(true),
            child: const Text('Currency to TZD (amount is currency)'),
          ),
          if (_message != null) Text(_message!),
          const SizedBox(height: 16),
          const Text('Your simulated balances'),
          for (final b in _balances)
            ListTile(title: Text('${b['code']}  ${b['amount']}')),
          const SelectableText(
            'Rates By Exchange Rate API: https://www.exchangerate-api.com',
          ),
        ],
      ),
    );
  }
}