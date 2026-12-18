import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api_service.dart';
import 'format.dart';
import 'theme.dart';

class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({super.key, required this.item, required this.myName});

  final HistoryItem item;
  final String myName;

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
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

  final GlobalKey _boundaryKey = GlobalKey();
  bool _busy = false;

  // A receipt never shows an email. Anything that looks like one becomes "Trinz user".
  String _safe(String name) {
    final n = name.trim();
    if (n.isEmpty || n.contains('@')) return 'Trinz user';
    return n;
  }

  void _say(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _download(List<int> bytes, String name) {
    final doc = globalContext.getProperty<JSObject>('document'.toJS);
    final a = doc.callMethod<JSObject>('createElement'.toJS, 'a'.toJS);
    a.setProperty(
      'href'.toJS,
      'data:image/png;base64,${base64Encode(bytes)}'.toJS,
    );
    a.setProperty('download'.toJS, name.toJS);
    a.callMethod<JSAny?>('click'.toJS);
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final obj = _boundaryKey.currentContext?.findRenderObject();
      if (obj == null) throw StateError('no picture area');
      final image = await (obj as dynamic).toImage(pixelRatio: 3.0) as ui.Image;
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('no picture data');
      final safeRef =
          widget.item.reference.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '');
      _download(data.buffer.asUint8List(), 'trinz-receipt-$safeRef.png');
      if (!mounted) return;
      _say('Picture saved. Look in your Downloads folder.');
    } catch (_) {
      if (!mounted) return;
      _say('Could not make the picture. Please try again.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _copyId() async {
    await Clipboard.setData(ClipboardData(text: widget.item.reference));
    if (!mounted) return;
    _say('Transaction ID copied');
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card() {
    final it = widget.item;
    final incoming = it.direction == 'in';
    final me = widget.myName.trim().isEmpty ? 'You' : widget.myName.trim();
    final from = incoming ? _safe(it.counterparty) : me;
    final to = incoming
        ? me
        : (it.type == 'burn' ? 'Burned' : _safe(it.counterparty));
    return Container(
      color: TrinzColors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: TrinzColors.darkBlue,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              children: [
                const Text(
                  'Trinz Currency',
                  style: TextStyle(
                    color: TrinzColors.gold,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  incoming ? 'Received' : 'Sent',
                  style: const TextStyle(color: TrinzColors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  '\u0166Z ${formatTzd(it.amountMicro)}',
                  style: const TextStyle(
                    color: TrinzColors.gold,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle, color: Colors.greenAccent, size: 18),
                    SizedBox(width: 6),
                    Text(
                      'Successful',
                      style: TextStyle(color: TrinzColors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _row('Type', _typeNames[it.type] ?? it.type),
                _row('From', from),
                _row('To', to),
                if (it.note.isNotEmpty) _row('Note', it.note),
                _row('Date', formatDate(it.createdAt)),
                _row('Transaction ID', it.reference),
                const Divider(),
                const Text(
                  'SIMULATED MONEY ONLY. Not a real payment.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: TrinzColors.purple,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Receipt')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RepaintBoundary(key: _boundaryKey, child: _card()),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _busy ? null : _save,
                    icon: const Icon(Icons.image),
                    label: const Text('Save picture'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _copyId,
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy transaction ID'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}