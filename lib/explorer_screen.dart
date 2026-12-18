import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api_service.dart';
import 'format.dart';
import 'theme.dart';

class ExplorerScreen extends StatefulWidget {
  const ExplorerScreen({super.key});

  @override
  State<ExplorerScreen> createState() => _ExplorerScreenState();
}

class _ExplorerScreenState extends State<ExplorerScreen> {
  static const Map<String, String> _typeNames = {
    'transfer': 'Transfer',
    'issue': 'New TZD issued',
    'burn': 'TZD burned',
    'gift': 'Gift card',
    'escrow_lock': 'Locked for a sale',
    'escrow_release': 'Released from a sale',
    'escrow_return': 'Returned to owner',
    'sim_deposit': 'Simulated deposit',
    'sim_withdrawal': 'Simulated withdrawal',
  };

  final TextEditingController _q = TextEditingController();
  bool _busy = true;
  String? _error;
  String _kind = 'recent';
  String _address = '';
  int _balance = 0;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final q = _q.text.trim();
      final data = await ApiService.instance
          .request('GET', '/explorer?q=${Uri.encodeQueryComponent(q)}');
      final list = (data['items'] as List<dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .toList();
      final addr = data['address'];
      if (!mounted) return;
      setState(() {
        _kind = data['kind'] as String;
        _items = list;
        if (addr is Map<String, dynamic>) {
          _address = addr['address'] as String;
          _balance = (addr['balance_micro'] as num).toInt();
        } else {
          _address = '';
          _balance = 0;
        }
        _busy = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _kind = 'error';
        _items = const [];
        _error = e.message;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _kind = 'error';
        _items = const [];
        _error = 'Something went wrong. Please try again.';
        _busy = false;
      });
    }
  }

  void _showLatest() {
    _q.clear();
    _search();
  }

  Future<void> _copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied')),
    );
  }

  String _heading() {
    if (_kind == 'tx') return 'Transaction';
    if (_kind == 'address') return 'Wallet activity';
    return 'Latest activity on the network';
  }

  Widget _addrLine(String label, String value) {
    final isAddr = value.startsWith('TZ');
    final text = Text(
      '$label $value',
      style: TextStyle(
        fontSize: 12,
        color: isAddr ? TrinzColors.purple : null,
        decoration: isAddr ? TextDecoration.underline : null,
      ),
    );
    if (!isAddr) return text;
    return InkWell(
      onTap: () {
        _q.text = value;
        _search();
      },
      child: text,
    );
  }

  Widget _addressCard() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: TrinzColors.purple),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Wallet address', style: TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          SelectableText(_address),
          const SizedBox(height: 8),
          const Text('Balance', style: TextStyle(fontSize: 12)),
          Text(
            '\u0166Z ${formatTzd(_balance)}',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: TrinzColors.darkBlue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(Map<String, dynamic> it) {
    final ref = it['reference'] as String;
    final type = it['type'] as String;
    final amount = (it['amount_micro'] as num).toInt();
    final time = DateTime.parse(it['created_at'] as String);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: TrinzColors.purple),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _typeNames[type] ?? type,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '\u0166Z ${formatTzd(amount)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: TrinzColors.darkBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _addrLine('From:', it['from'] as String),
          _addrLine('To:', it['to'] as String),
          const SizedBox(height: 4),
          Text(formatDate(time), style: const TextStyle(fontSize: 12)),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  ref,
                  style: const TextStyle(fontSize: 11),
                ),
              ),
              IconButton(
                tooltip: 'Copy transaction ID',
                icon: const Icon(Icons.copy, size: 18),
                onPressed: () => _copy(ref),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trinz Explorer')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'SIMULATED MONEY ONLY. The explorer shows wallet '
                      'addresses only, never names or emails.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _q,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _search(),
                      decoration: InputDecoration(
                        labelText: 'Address (TZ...) or transaction ID (TX-...)',
                        suffixIcon: IconButton(
                          tooltip: 'Search',
                          icon: const Icon(Icons.search),
                          onPressed: _busy ? null : _search,
                        ),
                      ),
                    ),
                    if (_kind != 'recent')
                      TextButton(
                        onPressed: _busy ? null : _showLatest,
                        child: const Text('Show latest transfers'),
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    if (_busy)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_error == null) ...[
                      if (_kind == 'address') _addressCard(),
                      const SizedBox(height: 16),
                      Text(
                        _heading(),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_items.isEmpty)
                        const Text('Nothing found.')
                      else
                        for (final it in _items) _tile(it),
                    ],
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