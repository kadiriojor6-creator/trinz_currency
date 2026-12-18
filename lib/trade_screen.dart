import 'dart:math';

import 'package:flutter/material.dart';

import 'api_service.dart';
import 'format.dart';

String _naira(int kobo) =>
    'NGN ${kobo ~/ 100}.${(kobo % 100).toString().padLeft(2, '0')}';

class TradeScreen extends StatefulWidget {
  const TradeScreen({super.key});

  @override
  State<TradeScreen> createState() => _TradeScreenState();
}

class _TradeScreenState extends State<TradeScreen> {
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _price = TextEditingController();
  List<Map<String, dynamic>> _offers = const [];
  int _kobo = 0;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _run(null);
  }

  @override
  void dispose() {
    _amount.dispose();
    _price.dispose();
    super.dispose();
  }

  void _say(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // Runs one action, then reloads. Buttons are off while it runs.
  Future<void> _run(Future<void> Function()? action) async {
    if (mounted) setState(() => _busy = true);
    try {
      if (action != null) await action();
    } on ApiException catch (e) {
      if (mounted) _say(e.message);
    }
    try {
      final data = await ApiService.instance.request('GET', '/market');
      final sim = await ApiService.instance.simInfo();
      if (!mounted) return;
      setState(() {
        _offers =
            (data['items'] as List<dynamic>).cast<Map<String, dynamic>>();
        _kobo = sim.nairaKobo;
      });
    } on ApiException catch (e) {
      if (mounted) _say(e.message);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<bool> _confirm(String text) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    return ok == true && mounted;
  }

  Future<void> _sell() async {
    final amount = _amount.text.trim();
    final naira = int.tryParse(_price.text.trim()) ?? 0;
    if (amount.isEmpty || naira <= 0) {
      _say('Enter the TZD amount and a whole naira price.');
      return;
    }
    final kobo = naira * 100;
    final fee = kobo * 5 ~/ 100;
    final text = 'Sell $amount TZD for ${_naira(kobo)}?\n'
        'Fee 5%: ${_naira(fee)}. You get ${_naira(kobo - fee)}.';
    if (!await _confirm(text)) return;
    final random = Random.secure();
    final key = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await _run(() async {
      await ApiService.instance.request('POST', '/market/sell', {
        'amount_tzd': amount,
        'price_kobo': kobo,
        'request_key': key,
      });
      _amount.clear();
      _price.clear();
      if (mounted) _say('Your offer is on the market.');
    });
  }

  Future<void> _act(String path, String id, String question) async {
    if (!await _confirm(question)) return;
    await _run(() async {
      await ApiService.instance.request('POST', path, {'offer_id': id});
      if (mounted) _say('Done.');
    });
  }

  Widget _offerTile(Map<String, dynamic> offer) {
    final id = offer['id'] as String;
    final amount = formatTzd((offer['amount_micro'] as num).toInt());
    final price = _naira((offer['price_kobo'] as num).toInt());
    final mine = offer['mine'] as bool;
    return Card(
      child: ListTile(
        title: Text('$amount TZD for $price'),
        subtitle: Text(mine ? 'Your offer' : 'From ${offer['seller']}'),
        trailing: TextButton(
          onPressed: _busy
              ? null
              : () => mine
                  ? _act('/market/cancel', id, 'Cancel your offer?')
                  : _act('/market/buy', id, 'Buy $amount TZD for $price?'),
          child: Text(mine ? 'Cancel' : 'Buy'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Practice market'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _busy ? null : () => _run(null),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Practice naira: ${_naira(_kobo)}'),
                  const SizedBox(height: 16),
                  const Text('Sell TZD'),
                  TextField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Amount (TZD)',
                    ),
                  ),
                  TextField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Total price (whole naira)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _busy ? null : _sell,
                    child: const Text('Sell'),
                  ),
                  const SizedBox(height: 24),
                  const Text('Offers'),
                  if (_offers.isEmpty) const Text('No offers now.'),
                  for (final offer in _offers) _offerTile(offer),
                  const SizedBox(height: 24),
                  const Text(
                    'SIMULATED MONEY ONLY.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}