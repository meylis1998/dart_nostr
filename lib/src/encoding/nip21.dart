import 'nip19.dart';

/// NIP-21: `nostr:` URI scheme.
///
/// Provides parsing and construction of `nostr:` URIs that embed
/// NIP-19 bech32-encoded entities.
///
/// Examples:
/// - `nostr:npub1...`
/// - `nostr:note1...`
/// - `nostr:nprofile1...`
/// - `nostr:nevent1...`
/// - `nostr:naddr1...`
class Nip21 {
  const Nip21._();

  static const String scheme = 'nostr:';

  /// Create a nostr: URI from a NIP-19 bech32 string.
  static String encode(String bech32) => '$scheme$bech32';

  /// Create a nostr: URI for a public key.
  static String encodeNpub(String publicKeyHex) =>
      '$scheme${Nip19.npubEncode(publicKeyHex)}';

  /// Create a nostr: URI for a note.
  static String encodeNote(String eventIdHex) =>
      '$scheme${Nip19.noteEncode(eventIdHex)}';

  /// Create a nostr: URI for a profile.
  static String encodeNprofile({
    required String pubkey,
    List<String> relays = const [],
  }) => '$scheme${Nip19.nprofileEncode(pubkey: pubkey, relays: relays)}';

  /// Create a nostr: URI for an event.
  static String encodeNevent({
    required String eventId,
    List<String> relays = const [],
    String? author,
    int? kind,
  }) =>
      '$scheme${Nip19.neventEncode(eventId: eventId, relays: relays, author: author, kind: kind)}';

  /// Create a nostr: URI for an addressable event.
  static String encodeNaddr({
    required String identifier,
    required String pubkey,
    required int kind,
    List<String> relays = const [],
  }) =>
      '$scheme${Nip19.naddrEncode(identifier: identifier, pubkey: pubkey, kind: kind, relays: relays)}';

  /// Parse a nostr: URI and decode its content.
  static Nip19Data decode(String uri) {
    if (!uri.startsWith(scheme)) {
      throw FormatException('Not a nostr: URI: $uri');
    }
    final bech32 = uri.substring(scheme.length);
    return Nip19.decodeBech32(bech32);
  }

  /// Check if a string is a valid nostr: URI.
  static bool isNostrUri(String uri) => uri.startsWith(scheme);

  /// Extract all nostr: URIs from a text string.
  static List<String> extractUris(String text) {
    final regex = RegExp(
      r'nostr:(npub|nsec|note|nprofile|nevent|naddr)1[a-z0-9]+',
    );
    return regex.allMatches(text).map((m) => m.group(0)!).toList();
  }

  /// Extract and decode all nostr: URIs from a text string.
  static List<Nip19Data> extractAndDecode(String text) {
    final uris = extractUris(text);
    final results = <Nip19Data>[];
    for (final uri in uris) {
      try {
        results.add(decode(uri));
      } catch (_) {
        // Skip invalid URIs
      }
    }
    return results;
  }
}
