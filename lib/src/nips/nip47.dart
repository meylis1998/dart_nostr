import 'dart:convert';

import '../core/event.dart';
import '../core/event_kind.dart';
import '../crypto/nip44.dart';

/// NIP-47: Nostr Wallet Connect (NWC).
///
/// Enables wallet operations (payments, balance checks) via Nostr events.
/// The wallet service publishes kind 13194 with supported methods,
/// and clients send kind 23194 requests / receive kind 23195 responses.
class Nip47 {
  const Nip47._();

  /// Standard NWC methods.
  static const String methodPayInvoice = 'pay_invoice';
  static const String methodMultiPayInvoice = 'multi_pay_invoice';
  static const String methodPayKeysend = 'pay_keysend';
  static const String methodMultiPayKeysend = 'multi_pay_keysend';
  static const String methodMakeInvoice = 'make_invoice';
  static const String methodLookupInvoice = 'lookup_invoice';
  static const String methodListTransactions = 'list_transactions';
  static const String methodGetBalance = 'get_balance';
  static const String methodGetInfo = 'get_info';

  /// Create a wallet connect request.
  static Event createRequest({
    required String clientPrivateKey,
    required String walletPubkey,
    required String method,
    Map<String, dynamic> params = const {},
  }) {
    final request = jsonEncode({'method': method, 'params': params});

    final encrypted = Nip44.encrypt(clientPrivateKey, walletPubkey, request);

    return Event.sign(
      kind: EventKind.walletRequest,
      content: encrypted,
      tags: [
        ['p', walletPubkey],
      ],
      privateKey: clientPrivateKey,
    );
  }

  /// Create a pay invoice request.
  static Event payInvoice({
    required String clientPrivateKey,
    required String walletPubkey,
    required String invoice,
    int? amount,
  }) {
    final params = <String, dynamic>{'invoice': invoice};
    if (amount != null) params['amount'] = amount;

    return createRequest(
      clientPrivateKey: clientPrivateKey,
      walletPubkey: walletPubkey,
      method: methodPayInvoice,
      params: params,
    );
  }

  /// Create a make invoice request.
  static Event makeInvoice({
    required String clientPrivateKey,
    required String walletPubkey,
    required int amount,
    String? description,
    int? expiry,
  }) {
    final params = <String, dynamic>{'amount': amount};
    if (description != null) params['description'] = description;
    if (expiry != null) params['expiry'] = expiry;

    return createRequest(
      clientPrivateKey: clientPrivateKey,
      walletPubkey: walletPubkey,
      method: methodMakeInvoice,
      params: params,
    );
  }

  /// Create a get balance request.
  static Event getBalance({
    required String clientPrivateKey,
    required String walletPubkey,
  }) {
    return createRequest(
      clientPrivateKey: clientPrivateKey,
      walletPubkey: walletPubkey,
      method: methodGetBalance,
    );
  }

  /// Decrypt a wallet response.
  static NwcResponse decryptResponse({
    required String clientPrivateKey,
    required Event responseEvent,
  }) {
    final decrypted = Nip44.decrypt(
      clientPrivateKey,
      responseEvent.pubkey,
      responseEvent.content,
    );
    final json = jsonDecode(decrypted) as Map<String, dynamic>;

    return NwcResponse(
      resultType: json['result_type'] as String?,
      result: json['result'] as Map<String, dynamic>?,
      error: json['error'] != null
          ? NwcError.fromJson(json['error'] as Map<String, dynamic>)
          : null,
    );
  }

  /// Parse a `nostr+walletconnect://` URI.
  static NwcConnectionUri? parseConnectionUri(String uri) {
    try {
      if (!uri.startsWith('nostr+walletconnect://')) return null;
      final parsed = Uri.parse(uri);
      return NwcConnectionUri(
        walletPubkey: parsed.host,
        relayUrl: parsed.queryParameters['relay'],
        secret: parsed.queryParameters['secret'],
        lud16: parsed.queryParameters['lud16'],
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}

/// NWC response.
class NwcResponse {
  final String? resultType;
  final Map<String, dynamic>? result;
  final NwcError? error;

  const NwcResponse({this.resultType, this.result, this.error});

  bool get isSuccess => error == null;
}

/// NWC error.
class NwcError {
  final String code;
  final String message;

  const NwcError({required this.code, required this.message});

  factory NwcError.fromJson(Map<String, dynamic> json) {
    return NwcError(
      code: json['code'] as String? ?? 'UNKNOWN',
      message: json['message'] as String? ?? '',
    );
  }
}

/// NWC connection URI components.
class NwcConnectionUri {
  final String walletPubkey;
  final String? relayUrl;
  final String? secret;
  final String? lud16;

  const NwcConnectionUri({
    required this.walletPubkey,
    this.relayUrl,
    this.secret,
    this.lud16,
  });
}
