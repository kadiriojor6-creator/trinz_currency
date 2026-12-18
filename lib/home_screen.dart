import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'admin_screen.dart';
import 'api_service.dart';
import 'exchange_screen.dart';
import 'explorer_screen.dart';
import 'format.dart';
import 'profile_screen.dart';
import 'receipt_screen.dart';
import 'trade_screen.dart';
import 'gifts_screen.dart';
import 'send_tab.dart';
import 'settings_screen.dart';
import 'theme.dart';
import 'welcome_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  bool _loading = true;
  String? _error;
  WalletInfo? _wallet;
  List<HistoryItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await _refresh();
  }

  Future<void> _refresh() async {
    try {
      final w = await ApiService.instance.wallet();
      final h = await ApiService.instance.history();
      if (!mounted) return;
      setState(() {
        _wallet = w;
        _items = h;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Something went wrong. Please try again.';
        _loading = false;
      });
    }
  }

  void _logout() {
    ApiService.instance.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    final wallet = _wallet;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_error != null || wallet == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error ?? 'Could not load your wallet.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _load,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    } else if (_index == 0) {
      body = _walletTab(wallet);
    } else if (_index == 1) {
      body = SendTab(balanceMicro: wallet.balanceMicro, onSent: _refresh);
    } else if (_index == 2) {
      body = _receiveTab(wallet);
    } else {
      body = _index == 3 ? _historyTab() : _moreTab();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trinz Currency'),
        actions: [
          IconButton(
            tooltip: 'My profile',
            icon: const Icon(Icons.account_circle),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProfileScreen(user: widget.user),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            label: 'Wallet',
          ),
          NavigationDestination(icon: Icon(Icons.send), label: 'Send'),
          NavigationDestination(
            icon: Icon(Icons.call_received),
            label: 'Receive',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'More'),
        ],
      ),
    );
  }

  Widget _balanceCard(WalletInfo wallet) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: TrinzColors.darkBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            'Hello, ${widget.user.displayName}',
            style: const TextStyle(color: TrinzColors.white),
          ),
          const SizedBox(height: 12),
          const Text(
            'Available balance',
            style: TextStyle(color: TrinzColors.white),
          ),
          const SizedBox(height: 4),
          Text(
            '\u0166Z ${formatTzd(wallet.balanceMicro)}',
            style: const TextStyle(
              color: TrinzColors.gold,
              fontSize: 34,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'TZD  |  SIMULATED MONEY ONLY',
            style: TextStyle(color: TrinzColors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _walletTab(WalletInfo wallet) {
    final recent = _items.take(5).toList();
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _balanceCard(wallet),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => setState(() => _index = 1),
                          child: const Text('Send'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _index = 2),
                          child: const Text('Receive'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Quick actions',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _quickAction(
                        Icons.currency_exchange,
                        'Exchange naira',
                        () => const ExchangeScreen(),
                      ),
                      _quickAction(
                        Icons.card_giftcard,
                        'Gift cards',
                        () => const GiftsScreen(),
                      ),
                      _quickAction(
                        Icons.travel_explore,
                        'Explorer',
                        () => const ExplorerScreen(),
                      ),
                      _quickAction(
                        Icons.storefront,
                        'Practice market',
                        () => const TradeScreen(),
                      ),
                    ],
                  ),                  const SizedBox(height: 24),
                  const Text(
                    'Recent activity',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  if (recent.isEmpty)
                    const Text('No activity yet.')
                  else
                    for (final it in recent) _historyTile(it),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickAction(IconData icon, String label, Widget Function() page) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => page()))
              .then((_) => _refresh());
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: TrinzColors.purple,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: TrinzColors.gold, size: 28),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _receiveTab(WalletInfo wallet) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'To receive TZD, give the sender your wallet address. '
                'They type it on their Send screen.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              _copyRow('Your wallet address', ApiService.instance.myAddress),
              const SizedBox(height: 16),
              _copyRow('Your email (optional)', widget.user.email),
              const SizedBox(height: 24),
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

  Widget _copyRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: TrinzColors.purple),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 4),
                SelectableText(value),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy',
            icon: const Icon(Icons.copy),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: value));
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Copied')),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _moreTab() {
    final isAdmin =
        widget.user.role == 'admin' || widget.user.role == 'founder';
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                _navTile(
                  Icons.settings,
                  'Account settings',
                  'Your details and security',
                  () => SettingsScreen(user: widget.user),
                ),
                if (isAdmin)
                  _navTile(
                    Icons.admin_panel_settings,
                    'Founder and admin dashboard',
                    'Treasury, supply and audit log',
                    () => const AdminScreen(),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _navTile(
    IconData icon,
    String title,
    String subtitle,
    Widget Function() page,
  ) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => page()))
            .then((_) => _refresh());
      },
    );
  }

  Widget _historyTab() {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Transaction history',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  if (_items.isEmpty)
                    const Text('No transactions yet.')
                  else
                    for (final it in _items) _historyTile(it),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _historyTile(HistoryItem it) {
    final incoming = it.direction == 'in';
    final sign = incoming ? '+' : '-';
    final color = incoming ? Colors.green : Colors.red;
    final who = incoming
        ? 'From ${it.counterparty}'
        : (it.type == 'burn' ? 'Burned' : 'To ${it.counterparty}');
    final subtitle = it.note.isEmpty
        ? formatDate(it.createdAt)
        : '${formatDate(it.createdAt)}\n${it.note}';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        incoming ? Icons.arrow_downward : Icons.arrow_upward,
        color: color,
      ),
      title: Text(who),
      subtitle: Text('$subtitle\nID: ${it.reference}\n(tap for receipt)'),
      isThreeLine: false,
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ReceiptScreen(
              item: it,
              myName: widget.user.displayName,
            ),
          ),
        );
      },
      trailing: Text(
        '$sign${formatTzd(it.amountMicro)}',
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}