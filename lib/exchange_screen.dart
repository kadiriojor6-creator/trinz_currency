import 'package:flutter/material.dart';

import 'api_service.dart';
import 'currency_screen.dart';
import 'convert_screen.dart';
import 'format.dart';
import 'theme.dart';

const String _n = '\u20A6';
const String _z = '\u0166';

String _naira(int kobo) => '$_n${formatTzd(kobo * 10000)}';

class ExchangeScreen extends StatefulWidget {
  const ExchangeScreen({super.key});

  @override
  State<ExchangeScreen> createState() => _ExchangeScreenState();
}

class _ExchangeScreenState extends State<ExchangeScreen> {
  final TextEditingController _topup = TextEditingController();
  final TextEditingController _buy = TextEditingController();
  final TextEditingController _sell = TextEditingController();
  final TextEditingController _wdAmount = TextEditingController();
  final TextEditingController _bank = TextEditingController();
  final TextEditingController _acct = TextEditingController();

  SimInfo? _info;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _topup.dispose();
    _buy.dispose();
    _sell.dispose();
    _wdAmount.dispose();
    _bank.dispose();
    _acct.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final info = await ApiService.instance.simInfo();
      if (!mounted) return;
      setState(() {
        _info = info;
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

  Future<void> _run(
    String confirmText,
    Future<String> Function() action,
    String done,
    List<TextEditingController> clear,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Please confirm'),
        content: Text(confirmText),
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
      await action();
      final info = await ApiService.instance.simInfo();
      if (!mounted) return;
      for (final c in clear) {
        c.clear();
      }
      setState(() {
        _info = info;
        _busy = false;
        _message = done;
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

  String _buyPreview(int rate) {
    final v = double.tryParse(_buy.text.trim());
    if (v == null || v <= 0) return '';
    return 'About $_z ${(v * 100 / rate).toStringAsFixed(6)} (simulated)';
  }

  String _sellPreview(int rate) {
    final v = double.tryParse(_sell.text.trim());
    if (v == null || v <= 0) return '';
    return 'About $_n${(v * rate / 100).toStringAsFixed(2)} (simulated)';
  }

  String _withdrawPreview() {
    final v = double.tryParse(_wdAmount.text.trim());
    if (v == null || v <= 0) return '';
    return 'Simulated fee 1%. The simulated bank gets about '
        '$_n${(v * 0.99).toStringAsFixed(2)}.';
  }

  Widget _section(String title, List<Widget> children) {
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
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (info == null) {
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
      final rate = info.rateKoboPerTzd;
      body = ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      border: Border.all(color: TrinzColors.gold),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'SIMULATED NAIRA. Not real money. Simulated example '
                      'rate: ${_naira(rate)} = ${_z}1. This is not an '
                      'official or guaranteed rate.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(20),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: TrinzColors.darkBlue,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Simulated naira balance',
                          style: TextStyle(color: TrinzColors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _naira(info.nairaKobo),
                          style: const TextStyle(
                            color: TrinzColors.gold,
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  if (_message != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _message!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.green),
                      ),
                    ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const CurrencyScreen()),
                    ),
                    child: const Text('All world currencies (SIMULATED)'),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const ConvertScreen()),
                    ),
                    child: const Text('Convert currencies (SIMULATED)'),
                  ),
                  const SizedBox(height: 16),
                  _section('Add simulated naira', [
                    TextField(
                      controller: _topup,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Amount ($_n)',
                        helperText:
                            'Up to ${_n}1,000,000 at a time, ${_n}5,000,000 in total',
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                                'Add $_n${_topup.text.trim()} of simulated naira?',
                                () => ApiService.instance
                                    .simTopup(_topup.text.trim()),
                                'Simulated naira added.',
                                [_topup],
                              ),
                      child: const Text('Add simulated naira'),
                    ),
                  ]),
                  _section('Buy TZD with simulated naira', [
                    TextField(
                      controller: _buy,
                      onChanged: (_) => setState(() {}),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Naira to spend ($_n)',
                        helperText: _buyPreview(rate),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                                'Buy TZD with $_n${_buy.text.trim()} '
                                'simulated naira?',
                                () => ApiService.instance
                                    .simBuy(_buy.text.trim()),
                                'TZD bought. Check your wallet.',
                                [_buy],
                              ),
                      child: const Text('Buy TZD'),
                    ),
                  ]),
                  _section('Sell TZD for simulated naira', [
                    TextField(
                      controller: _sell,
                      onChanged: (_) => setState(() {}),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'TZD to sell',
                        helperText: _sellPreview(rate),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                                'Sell $_z ${_sell.text.trim()} for simulated '
                                'naira?',
                                () => ApiService.instance
                                    .simSell(_sell.text.trim()),
                                'TZD sold for simulated naira.',
                                [_sell],
                              ),
                      child: const Text('Sell TZD'),
                    ),
                  ]),
                  _section('Withdraw simulated naira', [
                    TextField(
                      controller: _wdAmount,
                      onChanged: (_) => setState(() {}),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Amount ($_n)',
                        helperText: _withdrawPreview(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _bank,
                      decoration: const InputDecoration(
                        labelText: 'Bank or OPay (simulated)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _acct,
                      keyboardType: TextInputType.number,
                      maxLength: 10,
                      decoration: const InputDecoration(
                        labelText: 'Account number (10 digits)',
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                                'Withdraw $_n${_wdAmount.text.trim()} to '
                                '${_bank.text.trim()} (simulated, no real '
                                'money moves)?',
                                () => ApiService.instance.simWithdraw(
                                  naira: _wdAmount.text.trim(),
                                  bank: _bank.text.trim(),
                                  accountNumber: _acct.text.trim(),
                                ),
                                'Simulated withdrawal recorded. No real money '
                                    'was sent.',
                                [_wdAmount, _bank, _acct],
                              ),
                      child: const Text('Withdraw (simulated)'),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Exchange (simulated)')),
      body: SafeArea(child: body),
    );
  }
}