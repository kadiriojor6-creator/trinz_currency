import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      email: json['email'] as String,
      displayName: json['display_name'] as String,
      role: json['role'] as String,
    );
  }

  final String id;
  final String email;
  final String displayName;
  final String role;
}

class WalletInfo {
  const WalletInfo({
    required this.accountId,
    required this.type,
    required this.balanceMicro,
  });

  factory WalletInfo.fromJson(Map<String, dynamic> json) {
    return WalletInfo(
      accountId: json['account_id'] as String,
      type: json['type'] as String,
      balanceMicro: (json['balance_micro'] as num).toInt(),
    );
  }

  final String accountId;
  final String type;
  final int balanceMicro;
}

class HistoryItem {
  const HistoryItem({
    required this.reference,
    required this.type,
    required this.direction,
    required this.amountMicro,
    required this.note,
    required this.counterparty,
    required this.createdAt,
  });

  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    return HistoryItem(
      reference: json['reference'] as String,
      type: json['type'] as String,
      direction: json['direction'] as String,
      amountMicro: (json['amount_micro'] as num).toInt(),
      note: json['note'] as String,
      counterparty: json['counterparty'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final String reference;
  final String type;
  final String direction;
  final int amountMicro;
  final String note;
  final String counterparty;
  final DateTime createdAt;
}

class TreasuryInfo {
  const TreasuryInfo({
    required this.authorisedMicro,
    required this.issuedMicro,
    required this.burnedMicro,
    required this.existingMicro,
    required this.treasuryMicro,
    required this.founderMicro,
    required this.customersMicro,
    required this.escrowMicro,
    required this.circulationMicro,
  });

  factory TreasuryInfo.fromJson(Map<String, dynamic> json) {
    int n(String key) => (json[key] as num).toInt();
    return TreasuryInfo(
      authorisedMicro: n('authorised_micro'),
      issuedMicro: n('issued_micro'),
      burnedMicro: n('burned_micro'),
      existingMicro: n('existing_micro'),
      treasuryMicro: n('treasury_micro'),
      founderMicro: n('founder_micro'),
      customersMicro: n('customers_micro'),
      escrowMicro: n('escrow_micro'),
      circulationMicro: n('circulation_micro'),
    );
  }

  final int authorisedMicro;
  final int issuedMicro;
  final int burnedMicro;
  final int existingMicro;
  final int treasuryMicro;
  final int founderMicro;
  final int customersMicro;
  final int escrowMicro;
  final int circulationMicro;
}

class SimInfo {
  const SimInfo({required this.nairaKobo, required this.rateKoboPerTzd});

  factory SimInfo.fromJson(Map<String, dynamic> json) {
    return SimInfo(
      nairaKobo: (json['naira_kobo'] as num).toInt(),
      rateKoboPerTzd: (json['rate_kobo_per_tzd'] as num).toInt(),
    );
  }

  final int nairaKobo;
  final int rateKoboPerTzd;
}

class AuditItem {
  const AuditItem({
    required this.id,
    required this.action,
    required this.actor,
    required this.details,
    required this.createdAt,
  });

  factory AuditItem.fromJson(Map<String, dynamic> json) {
    return AuditItem(
      id: (json['id'] as num).toInt(),
      action: json['action'] as String,
      actor: json['actor'] as String,
      details: json['details'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final int id;
  final String action;
  final String actor;
  final String details;
  final DateTime createdAt;
}

class ApiService {
  ApiService._();

  static final ApiService instance = ApiService._();

  // The backend runs on your own computer (simulated money only).
  static const String baseUrl = 'http://127.0.0.1:8081';

  // The token is kept in memory only. Nothing is saved in the browser.
  String? _token;

  bool get isLoggedIn => _token != null;

  String _address = '';

  String get myAddress => _address;

  void logout() {
    _token = null;
  }

  Future<AppUser> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final data = await _send(
      'POST',
      '/register',
      body: {
        'email': email,
        'password': password,
        'display_name': displayName,
      },
    );
    return _readLogin(data);
  }

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final data = await _send(
      'POST',
      '/login',
      body: {'email': email, 'password': password},
    );
    return _readLogin(data);
  }

  Future<AppUser> me() async {
    final data = await _send('GET', '/me');
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<WalletInfo> wallet() async {
    final data = await _send('GET', '/wallet');
    _address = (data['address'] as String?) ?? '';
    return WalletInfo.fromJson(data['wallet'] as Map<String, dynamic>);
  }

  Future<String> send({
    required String toEmail,
    required String amountTzd,
    required String note,
    required String requestKey,
  }) async {
    final data = await _send(
      'POST',
      '/send',
      body: {
        'to_email': toEmail,
        'amount_tzd': amountTzd,
        'note': note,
        'request_key': requestKey,
      },
    );
    return data['reference'] as String;
  }

  Future<List<HistoryItem>> history() async {
    final data = await _send('GET', '/history');
    final list = data['items'] as List<dynamic>;
    return list
        .map((e) => HistoryItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<TreasuryInfo> treasury() async {
    final data = await _send('GET', '/treasury');
    return TreasuryInfo.fromJson(data['treasury'] as Map<String, dynamic>);
  }

  Future<SimInfo> simInfo() async {
    final data = await _send('GET', '/sim/info');
    return SimInfo.fromJson(data['sim'] as Map<String, dynamic>);
  }

  Future<String> _action(String path, Map<String, dynamic> body) async {
    final data = await _send('POST', path, body: body);
    return data['reference'] as String;
  }

  Future<String> simTopup(String naira) =>
      _action('/sim/topup', {'naira': naira});

  Future<String> simBuy(String naira) => _action('/sim/buy', {'naira': naira});

  Future<String> simSell(String amountTzd) =>
      _action('/sim/sell', {'amount_tzd': amountTzd});

  Future<String> simWithdraw({
    required String naira,
    required String bank,
    required String accountNumber,
  }) =>
      _action('/sim/withdraw', {
        'naira': naira,
        'bank': bank,
        'account_number': accountNumber,
      });

  Future<String> adminIssue({
    required String amountTzd,
    required String reason,
  }) =>
      _action('/admin/issue', {'amount_tzd': amountTzd, 'reason': reason});

  Future<String> adminBurn({
    required String amountTzd,
    required String reason,
  }) =>
      _action('/admin/burn', {'amount_tzd': amountTzd, 'reason': reason});

  Future<String> adminAuthorised({
    required String amountTzd,
    required String reason,
  }) =>
      _action('/admin/authorised', {'amount_tzd': amountTzd, 'reason': reason});

  Future<String> adminSend({
    required String toEmail,
    required String amountTzd,
    required String reason,
  }) =>
      _action('/admin/send', {
        'to_email': toEmail,
        'amount_tzd': amountTzd,
        'reason': reason,
      });

  Future<List<AuditItem>> audit() async {
    final data = await _send('GET', '/admin/audit');
    final list = data['items'] as List<dynamic>;
    return list
        .map((e) => AuditItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> rates() => _send('GET', '/rates');

  Future<List<dynamic>> simBalances() async =>
      (await _send('GET', '/sim/currencies'))['items'] as List<dynamic>;

  Future<String> simConvert(String code, String amount, bool back) =>
      _action('/sim/convert', {'code': code, 'amount': amount, 'back': back});

  Future<void> logoutEverywhere() async {
    await _send('POST', '/logout-all');
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) =>
      _send(method, path, body: body);

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _send(
      'POST',
      '/password',
      body: {
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    );
  }

  AppUser _readLogin(Map<String, dynamic> data) {
    _token = data['token'] as String?;
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{'Content-Type': 'application/json'};
    final token = _token;
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }

    http.Response response;
    try {
      if (method == 'POST') {
        response = await http
            .post(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(const Duration(seconds: 20));
      } else {
        response = await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 20));
      }
    } on TimeoutException {
      throw ApiException('The server took too long. Please try again.');
    } on http.ClientException {
      throw ApiException(
        'Cannot reach the server. Check that the backend is running.',
      );
    }

    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        data = decoded;
      }
    } on FormatException {
      data = {};
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }
    final message = data['error'];
    throw ApiException(
      message is String ? message : 'Something went wrong. Please try again.',
    );
  }
}