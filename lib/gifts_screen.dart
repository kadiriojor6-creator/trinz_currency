import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api_service.dart';
import 'convert_screen.dart';
import 'format.dart';
import 'theme.dart';

const List<int> _cardPrices = [
  5000,
  10000,
  25000,
  50000,
  100000,
  250000,
  500000,
  1000000,
];

class GiftsScreen extends StatefulWidget {
  const GiftsScreen({super.key});

  @override
  State<GiftsScreen> createState() => _GiftsScreenState();
}

class _GiftsScreenState extends State<GiftsScreen> {
  final TextEditingController _code = TextEditingController();
  List<Map<String, dynamic>> _mine = const [];
  List<Map<String, dynamic>> _market = const [];
  List<Map<String, dynamic>> _rates = const [];
  Map<String, String> _bal = const {};
  String _fx = 'TZD';
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _run(null);
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _list(String path) async {
    final data = await ApiService.instance.request('GET', path);
    return (data['items'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  void _say(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _loadFx() async {
    try {
      final r = await ApiService.instance.rates();
      final b = await ApiService.instance.simBalances();
      if (!mounted) return;
      setState(() {
        _rates = (r['currencies'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .where((c) => c['micro_per_usd'] != null && c['code'] != 'NGN')
            .toList();
        _bal = {
          for (final x in b.cast<Map<String, dynamic>>())
            x['code'] as String: x['amount'] as String,
        };
      });
    } on ApiException catch (_) {
      // Keep going without the currency list. TZD still works.
    }
  }

  // Runs one action, then reloads the lists. Buttons are off while it runs.
  Future<void> _run(Future<void> Function()? action) async {
    if (mounted) setState(() => _busy = true);
    try {
      if (action != null) await action();
    } on ApiException catch (e) {
      if (mounted) _say(e.message);
    }
    try {
      final mine = await _list('/gifts');
      final market = await _list('/gifts/market');
      if (!mounted) return;
      setState(() {
        _mine = mine;
        _market = market;
      });
    } on ApiException catch (e) {
      if (mounted) _say(e.message);
    }
    await _loadFx();
    if (mounted) setState(() => _busy = false);
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) {
    return ApiService.instance.request('POST', path, body);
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

  int? _rate() {
    for (final c in _rates) {
      if (c['code'] == _fx) return (c['micro_per_usd'] as num).toInt();
    }
    return null;
  }

  String _commas(BigInt n) {
    return n.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+$)'),
          (_) => ',',
        );
  }

  // The price of a card in the chosen currency (SIMULATED, about).
  String _priceIn(int tzdMicro) {
    final rate = _rate();
    if (_fx == 'TZD' || rate == null) {
      return '\u0166Z ${formatTzd(tzdMicro)}';
    }
    final prod = BigInt.from(tzdMicro) * BigInt.from(rate);
    final units = (prod + BigInt.from(999)) ~/ BigInt.from(1000);
    final cents = (units + BigInt.from(9999)) ~/ BigInt.from(10000);
    final whole = _commas(cents ~/ BigInt.from(100));
    final rest = (cents % BigInt.from(100)).toString().padLeft(2, '0');
    return '$whole.$rest $_fx';
  }

  bool _noRate() {
    if (_fx != 'TZD' && _rate() == null) {
      _say('No rate for this currency yet. Try again in a moment.');
      return true;
    }
    return false;
  }

  Future<void> _buy(int price) async {
    if (_noRate()) return;
    final about = _fx == 'TZD' ? '' : 'about ';
    if (!await _confirm('Buy a card for $about${_priceIn(price)}?')) return;
    final random = Random.secure();
    final key = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await _run(() async {
      if (_fx == 'TZD') {
        await _post('/gifts/buy', {'amount_micro': price, 'request_key': key});
      } else {
        await _post('/gifts/buy-fx', {
          'amount_micro': price,
          'request_key': key,
          'currency': _fx,
        });
      }
      if (mounted) _say('Card bought. See My cards.');
    });
  }

  Future<void> _redeem() async {
    final code = _code.text.trim();
    if (code.isEmpty) return;
    await _run(() async {
      await _post('/gifts/redeem', {'code': code});
      _code.clear();
      if (mounted) _say('Card used. The TZD is in your wallet.');
    });
  }

  Future<void> _showCode(String cardId) async {
    String? code;
    await _run(() async {
      final data = await _post('/gifts/code', {'card_id': cardId});
      code = data['reference'] as String;
    });
    final shown = code;
    if (shown == null || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Secret code'),
        content: SelectableText('$shown\n\nAnyone with this code gets the TZD.'),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: shown)),
            child: const Text('Copy'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _sell(String cardId) async {
    var typed = '';
    final price = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sell this card'),
        content: TextField(
          onChanged: (v) => typed = v,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Price (TZD)',
            helperText: '5% fee is taken from the sale',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(typed.trim()),
            child: const Text('Sell'),
          ),
        ],
      ),
    );
    if (price == null || price.isEmpty || !mounted) return;
    await _setPrice(cardId, price);
  }

  Future<void> _setPrice(String cardId, String price) {
    return _run(() async {
      await _post('/gifts/price', {'card_id': cardId, 'price_tzd': price});
    });
  }

  Future<void> _buyListed(Map<String, dynamic> card) async {
    if (_noRate()) return;
    final price = (card['sale_price_micro'] as num).toInt();
    final about = _fx == 'TZD' ? '' : 'about ';
    if (!await _confirm('Pay $about${_priceIn(price)} for this card?')) return;
    await _run(() async {
      if (_fx == 'TZD') {
        await _post('/gifts/market-buy', {
          'card_id': card['id'],
          'amount_micro': price,
        });
      } else {
        await _post('/gifts/market-buy-fx', {
          'card_id': card['id'],
          'amount_micro': price,
          'currency': _fx,
        });
      }
      if (mounted) _say('Card bought. See My cards.');
    });
  }

  Future<void> _openConvert() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ConvertScreen()),
    );
    if (mounted) await _run(null);
  }

  Widget _fxBox() {
    final bal = _bal[_fx];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownMenu<String>(
          label: const Text('Pay with'),
          initialSelection: _fx,
          enableFilter: true,
          requestFocusOnTap: true,
          menuHeight: 300,
          onSelected: (v) {
            if (v != null) setState(() => _fx = v);
          },
          dropdownMenuEntries: [
            const DropdownMenuEntry<String>(
              value: 'TZD',
              label: 'TZD (my wallet)',
            ),
            for (final c in _rates)
              DropdownMenuEntry<String>(
                value: c['code'] as String,
                label: '${c['code']} ${c['name']}',
              ),
          ],
        ),
        if (_fx != 'TZD') ...[
          const SizedBox(height: 4),
          Text('Your simulated $_fx balance: ${bal ?? '0'}'),
          TextButton(
            onPressed: _busy ? null : _openConvert,
            child: Text('Get simulated $_fx (Convert)'),
          ),
        ],
      ],
    );
  }

  Widget _page(List<Widget> children) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...children,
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
    );
  }

  Widget _buyPage() {
    return _page([
      _fxBox(),
      const SizedBox(height: 16),
      const Text('Use a code'),
      TextField(
        controller: _code,
        decoration: const InputDecoration(labelText: 'Gift card code'),
      ),
      const SizedBox(height: 8),
      ElevatedButton(
        onPressed: _busy ? null : _redeem,
        child: const Text('Use card'),
      ),
      const SizedBox(height: 24),
      const Text('Buy a card'),
      for (final price in _cardPrices)
        ListTile(
          title: Text('\u0166Z ${formatTzd(price)}'),
          subtitle: Text(
            _fx == 'TZD'
                ? 'Target value \$${price ~/ 1000} (simulated)'
                : 'Pay about ${_priceIn(price)} (simulated)',
          ),
          trailing: TextButton(
            onPressed: _busy ? null : () => _buy(price),
            child: const Text('Buy'),
          ),
        ),
    ]);
  }

  Widget _mineTile(Map<String, dynamic> card) {
    final id = card['id'] as String;
    final amount = (card['amount_micro'] as num).toInt();
    final sale = (card['sale_price_micro'] as num?)?.toInt();
    final used = card['status'] != 'active';
    var status = 'Ready';
    if (used) status = 'Used';
    if (sale != null) status = 'For sale at ${formatTzd(sale)} TZD';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('\u0166Z ${formatTzd(amount)}'),
            Text(status),
            if (!used)
              Wrap(
                spacing: 8,
                children: [
                  if (sale == null) ...[
                    TextButton(
                      onPressed: _busy ? null : () => _showCode(id),
                      child: const Text('Show code'),
                    ),
                    TextButton(
                      onPressed: _busy ? null : () => _sell(id),
                      child: const Text('Sell'),
                    ),
                  ] else
                    TextButton(
                      onPressed: _busy ? null : () => _setPrice(id, ''),
                      child: const Text('Stop selling'),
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
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Gift cards'),
          bottom: const TabBar(
            labelColor: TrinzColors.gold,
            unselectedLabelColor: TrinzColors.white,
            indicatorColor: TrinzColors.gold,
            tabs: [
              Tab(text: 'Buy and use'),
              Tab(text: 'My cards'),
              Tab(text: 'Market'),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh),
              onPressed: _busy ? null : () => _run(null),
            ),
          ],
        ),
        body: TabBarView(
          children: [
            _buyPage(),
            _page([
              if (_mine.isEmpty) const Text('You have no cards yet.'),
              for (final card in _mine) _mineTile(card),
            ]),
            _page([
              _fxBox(),
              const SizedBox(height: 16),
              if (_market.isEmpty) const Text('No cards for sale now.'),
              for (final card in _market)
                ListTile(
                  title: Text(
                    '\u0166Z ${formatTzd((card['amount_micro'] as num).toInt())} card',
                  ),
                  subtitle: Text(
                    'Price ${_priceIn((card['sale_price_micro'] as num).toInt())} '
                    'from ${card['seller']}',
                  ),
                  trailing: TextButton(
                    onPressed: _busy ? null : () => _buyListed(card),
                    child: const Text('Buy'),
                  ),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}