import '../encoding/nip19.dart';
import '../encoding/nip21.dart';

/// NIP-27: Text Note References.
///
/// Standardizes how references to other events and profiles are
/// included in text content using `nostr:` URIs (NIP-21).
class Nip27 {
  const Nip27._();

  /// Create a reference to a profile in text content.
  static String mentionProfile(
    String pubkey, {
    List<String> relays = const [],
  }) {
    if (relays.isEmpty) {
      return 'nostr:${Nip19.npubEncode(pubkey)}';
    }
    return 'nostr:${Nip19.nprofileEncode(pubkey: pubkey, relays: relays)}';
  }

  /// Create a reference to a note in text content.
  static String mentionNote(
    String eventId, {
    List<String> relays = const [],
    String? author,
  }) {
    if (relays.isEmpty && author == null) {
      return 'nostr:${Nip19.noteEncode(eventId)}';
    }
    return 'nostr:${Nip19.neventEncode(eventId: eventId, relays: relays, author: author)}';
  }

  /// Create a reference to an addressable event in text content.
  static String mentionAddress({
    required String identifier,
    required String pubkey,
    required int kind,
    List<String> relays = const [],
  }) {
    return 'nostr:${Nip19.naddrEncode(identifier: identifier, pubkey: pubkey, kind: kind, relays: relays)}';
  }

  /// Extract all references from text content.
  static List<Nip19Data> extractReferences(String content) {
    return Nip21.extractAndDecode(content);
  }

  /// Replace nostr: URIs in text with display-friendly text using a formatter.
  static String replaceReferences(
    String content,
    String Function(Nip19Data data) formatter,
  ) {
    final regex = RegExp(
      r'nostr:(npub|note|nprofile|nevent|naddr|nrelay)1[a-z0-9]+',
    );
    return content.replaceAllMapped(regex, (match) {
      try {
        final data = Nip21.decode(match.group(0)!);
        return formatter(data);
      } on FormatException {
        return match.group(0)!;
      }
    });
  }
}
