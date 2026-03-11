import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/event.dart';
import '../core/event_kind.dart';
import '../encoding/bech32.dart';

/// NIP-57: Lightning Zaps.
///
/// Defines zap requests (kind 9734) and zap receipts (kind 9735)
/// for Lightning Network payments on Nostr.
class Nip57 {
  const Nip57._();

  /// Create a zap request event.
  ///
  /// This event is sent to the recipient's LNURL pay endpoint.
  static Event createZapRequest({
    required String privateKey,
    required String recipientPubkey,
    required int amountMillisats,
    required List<String> relays,
    String? eventId,
    String? addressableCoordinate,
    String content = '',
    String? lnurl,
  }) {
    final tags = <List<String>>[
      ['p', recipientPubkey],
      ['amount', amountMillisats.toString()],
      ['relays', ...relays],
      if (eventId != null) ['e', eventId],
      if (addressableCoordinate != null) ['a', addressableCoordinate],
      if (lnurl != null) ['lnurl', lnurl],
    ];

    return Event.sign(
      kind: EventKind.zapRequest,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse a zap receipt event.
  static ZapReceipt? parseZapReceipt(Event event) {
    if (event.kind != EventKind.zapReceipt) return null;

    final bolt11 = event.getFirstTagValue('bolt11');
    final description = event.getFirstTagValue('description');
    final preimage = event.getFirstTagValue('preimage');
    final zapRequestEventId = event.getFirstTagValue('e');
    final recipientPubkey = event.getFirstTagValue('p');

    // Parse the embedded zap request
    Event? zapRequest;
    if (description != null) {
      try {
        zapRequest = Event.fromJsonString(description);
      } on FormatException {
        // ignore
      } on TypeError {
        // ignore
      }
    }

    // Extract amount from zap request
    int? amountMillisats;
    if (zapRequest != null) {
      final amountStr = zapRequest.getFirstTagValue('amount');
      amountMillisats = amountStr != null ? int.tryParse(amountStr) : null;
    }

    return ZapReceipt(
      bolt11: bolt11,
      preimage: preimage,
      zapRequest: zapRequest,
      recipientPubkey: recipientPubkey,
      eventId: zapRequestEventId,
      amountMillisats: amountMillisats,
      senderPubkey: zapRequest?.pubkey,
      content: zapRequest?.content ?? '',
    );
  }

  /// Parse the zap sender's pubkey from a zap receipt.
  static String? getZapSender(Event zapReceipt) {
    final desc = zapReceipt.getFirstTagValue('description');
    if (desc == null) return null;
    try {
      final request = Event.fromJsonString(desc);
      return request.pubkey;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// Fetch and parse an LNURL-pay endpoint.
  ///
  /// Decodes a bech32-encoded LNURL to its URL, fetches the endpoint,
  /// and returns the parsed response including Nostr zap support info.
  static Future<LnurlPayResponse> fetchLnurlPayEndpoint(
    String lnurl, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    // Decode bech32 LNURL to get the URL
    final decoded = Bech32.decode(lnurl.toLowerCase());
    if (decoded.hrp != 'lnurl') {
      throw FormatException('Invalid LNURL: expected "lnurl" prefix');
    }
    final url = utf8.decode(decoded.data);

    final response = await http.get(Uri.parse(url)).timeout(timeout);
    if (response.statusCode != 200) {
      throw Exception('Failed to fetch LNURL endpoint: ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    if (json['status'] == 'ERROR') {
      throw Exception('LNURL error: ${json['reason']}');
    }

    return LnurlPayResponse.fromJson(json);
  }

  /// Get the total zap amount from a list of zap receipts.
  static int totalZapAmount(List<Event> zapReceipts) {
    var total = 0;
    for (final receipt in zapReceipts) {
      final parsed = parseZapReceipt(receipt);
      if (parsed?.amountMillisats != null) {
        total += parsed!.amountMillisats!;
      }
    }
    return total;
  }
}

/// Parsed zap receipt data.
class ZapReceipt {
  final String? bolt11;
  final String? preimage;
  final Event? zapRequest;
  final String? recipientPubkey;
  final String? eventId;
  final int? amountMillisats;
  final String? senderPubkey;
  final String content;

  const ZapReceipt({
    this.bolt11,
    this.preimage,
    this.zapRequest,
    this.recipientPubkey,
    this.eventId,
    this.amountMillisats,
    this.senderPubkey,
    this.content = '',
  });

  /// Amount in sats.
  int? get amountSats =>
      amountMillisats != null ? amountMillisats! ~/ 1000 : null;
}

/// LNURL-pay endpoint response data.
class LnurlPayResponse {
  /// The callback URL to request an invoice from.
  final String callback;

  /// Maximum sendable amount in millisatoshis.
  final int maxSendable;

  /// Minimum sendable amount in millisatoshis.
  final int minSendable;

  /// Metadata JSON string.
  final String metadata;

  /// Whether this endpoint supports Nostr zaps.
  final bool allowsNostr;

  /// The pubkey of the recipient's LNURL provider (for zap receipt verification).
  final String? nostrPubkey;

  const LnurlPayResponse({
    required this.callback,
    required this.maxSendable,
    required this.minSendable,
    required this.metadata,
    this.allowsNostr = false,
    this.nostrPubkey,
  });

  factory LnurlPayResponse.fromJson(Map<String, dynamic> json) {
    return LnurlPayResponse(
      callback: json['callback'] as String,
      maxSendable: json['maxSendable'] as int,
      minSendable: json['minSendable'] as int,
      metadata: json['metadata'] as String,
      allowsNostr: json['allowsNostr'] as bool? ?? false,
      nostrPubkey: json['nostrPubkey'] as String?,
    );
  }
}
