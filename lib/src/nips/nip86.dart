import 'dart:convert';

import 'package:http/http.dart' as http;

import 'nip98.dart';

/// NIP-86: Relay Management API.
///
/// JSON-RPC over HTTP with NIP-98 authentication for relay administration.
/// Content-Type: `application/nostr+json+rpc`
class Nip86 {
  const Nip86._();

  /// Create a relay management client.
  static RelayManagement createClient({
    required String relayUrl,
    required String privateKey,
  }) {
    return RelayManagement(relayUrl: relayUrl, privateKey: privateKey);
  }
}

/// Relay management API client.
class RelayManagement {
  final String relayUrl;
  final String privateKey;
  final http.Client _httpClient;
  final Duration timeout;

  RelayManagement({
    required this.relayUrl,
    required this.privateKey,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 30),
  }) : _httpClient = httpClient ?? http.Client();

  String get _httpUrl {
    var url = relayUrl;
    if (url.startsWith('wss://')) {
      url = 'https://${url.substring(6)}';
    } else if (url.startsWith('ws://')) {
      url = 'http://${url.substring(5)}';
    }
    return url;
  }

  /// Get supported management methods.
  Future<List<String>> supportedMethods() async {
    final result = await _call('supportedmethods', []);
    return (result as List).cast<String>();
  }

  /// Ban a pubkey.
  Future<bool> banPubkey(String pubkey, {String? reason}) async {
    final params = [pubkey];
    if (reason != null) params.add(reason);
    return await _call('banpubkey', params) as bool;
  }

  /// Unban a pubkey.
  Future<bool> unbanPubkey(String pubkey) async =>
      await _call('unbanpubkey', [pubkey]) as bool;

  /// List banned pubkeys.
  Future<List<BannedEntry>> listBannedPubkeys() async {
    final result = await _call('listbannedpubkeys', []);
    return (result as List)
        .map((e) => BannedEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Allow a pubkey.
  Future<bool> allowPubkey(String pubkey, {String? reason}) async {
    final params = [pubkey];
    if (reason != null) params.add(reason);
    return await _call('allowpubkey', params) as bool;
  }

  /// Unallow a pubkey.
  Future<bool> unallowPubkey(String pubkey) async =>
      await _call('unallowpubkey', [pubkey]) as bool;

  /// List allowed pubkeys.
  Future<List<AllowedEntry>> listAllowedPubkeys() async {
    final result = await _call('listallowedpubkeys', []);
    return (result as List)
        .map((e) => AllowedEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// List events needing moderation.
  Future<List<Map<String, dynamic>>> listEventsNeedingModeration() async {
    final result = await _call('listeventsneedingmoderation', []);
    return (result as List).cast<Map<String, dynamic>>();
  }

  /// Allow an event.
  Future<bool> allowEvent(String eventId) async =>
      await _call('allowevent', [eventId]) as bool;

  /// Ban an event.
  Future<bool> banEvent(String eventId) async =>
      await _call('banevent', [eventId]) as bool;

  /// List banned events.
  Future<List<BannedEntry>> listBannedEvents() async {
    final result = await _call('listbannedevents', []);
    return (result as List)
        .map((e) => BannedEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Change relay name.
  Future<bool> changeRelayName(String name) async =>
      await _call('changerelayname', [name]) as bool;

  /// Change relay description.
  Future<bool> changeRelayDescription(String description) async =>
      await _call('changerelaydescription', [description]) as bool;

  /// Change relay icon.
  Future<bool> changeRelayIcon(String url) async =>
      await _call('changerelayicon', [url]) as bool;

  /// Allow a kind.
  Future<bool> allowKind(int kind) async =>
      await _call('allowkind', [kind]) as bool;

  /// Disallow a kind.
  Future<bool> disallowKind(int kind) async =>
      await _call('disallowkind', [kind]) as bool;

  /// List allowed kinds.
  Future<List<int>> listAllowedKinds() async {
    final result = await _call('listallowedkinds', []);
    return (result as List).cast<int>();
  }

  /// Block an IP address.
  Future<bool> blockIp(String ip, {String? reason}) async {
    final params = <dynamic>[ip];
    if (reason != null) params.add(reason);
    return await _call('blockip', params) as bool;
  }

  /// Unblock an IP address.
  Future<bool> unblockIp(String ip) async =>
      await _call('unblockip', [ip]) as bool;

  /// List blocked IPs.
  Future<List<BannedEntry>> listBlockedIps() async {
    final result = await _call('listblockedips', []);
    return (result as List)
        .map((e) => BannedEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Make a JSON-RPC call to the relay management API.
  Future<dynamic> _call(String method, List<dynamic> params) async {
    final authEvent = Nip98.createAuthEvent(
      privateKey: privateKey,
      url: _httpUrl,
      method: 'POST',
    );
    final authHeader = Nip98.createAuthHeader(authEvent);

    final body = jsonEncode({
      'method': method,
      'params': params,
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
    });

    final response = await _httpClient
        .post(
          Uri.parse(_httpUrl),
          headers: {
            'Content-Type': 'application/nostr+json+rpc',
            'Authorization': authHeader,
          },
          body: body,
        )
        .timeout(timeout);

    if (response.statusCode != 200) {
      throw Exception('Relay management API error: ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    if (json.containsKey('error')) {
      throw RelayManagementError(
        code: json['error']['code'] as int? ?? -1,
        message: json['error']['message'] as String? ?? 'Unknown error',
      );
    }

    return json['result'];
  }

  void dispose() => _httpClient.close();
}

/// Relay management API error.
class RelayManagementError implements Exception {
  final int code;
  final String message;

  const RelayManagementError({required this.code, required this.message});

  @override
  String toString() => 'RelayManagementError($code): $message';
}

/// A banned entry (pubkey, event, or IP).
class BannedEntry {
  final String id;
  final String? reason;

  const BannedEntry({required this.id, this.reason});

  factory BannedEntry.fromJson(Map<String, dynamic> json) => BannedEntry(
    id: json['id'] as String? ?? json['pubkey'] as String? ?? '',
    reason: json['reason'] as String?,
  );
}

/// An allowed entry.
class AllowedEntry {
  final String id;
  final String? reason;

  const AllowedEntry({required this.id, this.reason});

  factory AllowedEntry.fromJson(Map<String, dynamic> json) => AllowedEntry(
    id: json['id'] as String? ?? json['pubkey'] as String? ?? '',
    reason: json['reason'] as String?,
  );
}
