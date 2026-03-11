import 'dart:convert';

import 'package:http/http.dart' as http;

/// NIP-05: Mapping Nostr keys to DNS-based internet identifiers.
///
/// Verifies identifiers in the format `name@domain` by fetching
/// `https://domain/.well-known/nostr.json?name=name`.
class Nip05 {
  const Nip05._();

  /// Verify a NIP-05 identifier and return the associated pubkey.
  ///
  /// Returns the pubkey if verified, or null if verification fails.
  static Future<Nip05Result?> verify(
    String identifier, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final parts = identifier.split('@');
    if (parts.length != 2) return null;

    final name = parts[0];
    final domain = parts[1];

    try {
      final url = 'https://$domain/.well-known/nostr.json?name=$name';
      final response = await http.get(Uri.parse(url)).timeout(timeout);

      if (response.statusCode != 200) return null;

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final names = json['names'] as Map<String, dynamic>?;
      if (names == null) return null;

      final pubkey = names[name] as String?;
      if (pubkey == null) return null;

      // Parse optional relay hints
      final relays = <String>[];
      final relayMap = json['relays'] as Map<String, dynamic>?;
      if (relayMap != null && relayMap.containsKey(pubkey)) {
        final userRelays = relayMap[pubkey] as List?;
        if (userRelays != null) {
          relays.addAll(userRelays.map((r) => r.toString()));
        }
      }

      return Nip05Result(
        identifier: identifier,
        pubkey: pubkey,
        relays: relays,
      );
    } on Exception {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// Check if a pubkey matches a NIP-05 identifier.
  static Future<bool> verifyPubkey(
    String identifier,
    String expectedPubkey,
  ) async {
    final result = await verify(identifier);
    return result != null && result.pubkey == expectedPubkey;
  }

  /// Parse a NIP-05 identifier into name and domain parts.
  static ({String name, String domain})? parseIdentifier(String identifier) {
    final parts = identifier.split('@');
    if (parts.length != 2) return null;
    return (name: parts[0], domain: parts[1]);
  }
}

/// Result of a NIP-05 verification.
class Nip05Result {
  final String identifier;
  final String pubkey;
  final List<String> relays;

  const Nip05Result({
    required this.identifier,
    required this.pubkey,
    this.relays = const [],
  });
}
