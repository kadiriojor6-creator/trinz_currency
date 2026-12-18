import 'package:flutter/material.dart';

import 'api_service.dart';
import 'theme.dart';

class CurrencyScreen extends StatefulWidget {
  const CurrencyScreen({super.key});

  @override
  State<CurrencyScreen> createState() => _CurrencyScreenState();
}

class _CurrencyScreenState extends State<CurrencyScreen> {
  List<Map<String, dynamic>> _all = [];
  bool _loading = true;
  bool _stale = false;
  String? _error;
  String _amount = '1';
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ApiService.instance.rates();
      if (!mounted) return;
      setState(() {
        _all = (data['currencies'] as List<dynamic>)
            .cast<Map<String, dynamic>>();
        _stale = data['stale'] == true;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  BigInt? _tzdMicro() {
    final m = RegExp(r'^(\d{1,12})(\.\d{0,6})?$').firstMatch(_amount.trim());
    if (m == null) return null;
    final frac = (m.group(2) ?? '.').substring(1).padRight(6, '0');
    return BigInt.parse('${m.group(1)}$frac');
  }

  // 1 TZD = 1000 USD is only a target.
  String _value(Map<String, dynamic> c) {
    final rate = c['micro_per_usd'] as num?;
    final tzd = _tzdMicro();
    if (rate == null) return 'No rate';
    if (tzd == null) return '-';
    final micro = tzd * BigInt.from(rate.toInt()) ~/ BigInt.from(1000);
    final cents = micro ~/ BigInt.from(10000);
    final whole = (cents ~/ BigInt.from(100)).toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+$)'),
          (_) => ',',
        );
    final rest = (cents % BigInt.from(100)).toString().padLeft(2, '0');
    return '$whole.$rest';
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.trim().toLowerCase();
    final shown = _all
        .where((c) => '${c['code']} ${c['name']}'.toLowerCase().contains(q))
        .toList();
    final dates = _all
        .map((c) => c['rate_updated_at'] as String?)
        .whereType<String>()
        .toList()
      ..sort();
    final updated = dates.isEmpty ? 'never' : dates.last;

    return Scaffold(
      appBar: AppBar(title: const Text('World currencies (SIMULATED)')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    'SIMULATED, indicative, not official. Based on a TARGET of '
                    '1 TZD = 1,000 USD, which is not guaranteed. Real money '
                    'conversion needs licences and partners.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: TrinzColors.purple),
                  ),
                  Text('Rates updated: $updated'),
                  if (_stale) const Text('Could not refresh. Showing old rates.'),
                  if (_error != null)
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  TextFormField(
                    initialValue: _amount,
                    decoration: const InputDecoration(labelText: 'TZD amount'),
                    onChanged: (v) => setState(() => _amount = v),
                  ),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Search currency (example: NGN or Naira)',
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: shown.length,
                      itemBuilder: (_, i) => ListTile(
                        title: Text('${shown[i]['code']}  ${_value(shown[i])}'),
                        subtitle: Text('${shown[i]['name']} (SIMULATED)'),
                      ),
                    ),
                  ),
                  const SelectableText(
                    'Rates By Exchange Rate API: https://www.exchangerate-api.com',
                  ),
                ],
              ),
            ),
    );
  }
}