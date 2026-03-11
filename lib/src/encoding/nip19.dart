import 'dart:convert';
import 'dart:typed_data';

import 'package:convert/convert.dart';

import 'bech32.dart';
import 'tlv.dart';

/// NIP-19: bech32-encoded entities for human-readable Nostr identifiers.
///
/// Provides encoding/decoding for:
/// - `npub` - public keys
/// - `nsec` - private keys
/// - `note` - event IDs
/// - `nprofile` - profiles with relay hints
/// - `nevent` - events with relay hints
/// - `naddr` - addressable event coordinates
class Nip19 {
  const Nip19._();

  // ============================================================
  // Simple encoding (bare keys/ids)
  // ============================================================

  /// Encode a public key (hex) to npub format.
  static String npubEncode(String publicKeyHex) {
    return Bech32.encode('npub', Uint8List.fromList(hex.decode(publicKeyHex)));
  }

  /// Decode an npub string to a hex public key.
  static String npubDecode(String npub) {
    final decoded = Bech32.decode(npub);
    if (decoded.hrp != 'npub') {
      throw FormatException('Expected npub prefix, got ${decoded.hrp}');
    }
    return hex.encode(decoded.data);
  }

  /// Encode a private key (hex) to nsec format.
  static String nsecEncode(String privateKeyHex) {
    return Bech32.encode('nsec', Uint8List.fromList(hex.decode(privateKeyHex)));
  }

  /// Decode an nsec string to a hex private key.
  static String nsecDecode(String nsec) {
    final decoded = Bech32.decode(nsec);
    if (decoded.hrp != 'nsec') {
      throw FormatException('Expected nsec prefix, got ${decoded.hrp}');
    }
    return hex.encode(decoded.data);
  }

  /// Encode an event ID (hex) to note format.
  static String noteEncode(String eventIdHex) {
    return Bech32.encode('note', Uint8List.fromList(hex.decode(eventIdHex)));
  }

  /// Decode a note string to a hex event ID.
  static String noteDecode(String note) {
    final decoded = Bech32.decode(note);
    if (decoded.hrp != 'note') {
      throw FormatException('Expected note prefix, got ${decoded.hrp}');
    }
    return hex.encode(decoded.data);
  }

  // ============================================================
  // TLV-based encoding (shareable identifiers with metadata)
  // ============================================================

  /// Encode a profile identifier with optional relay hints.
  static String nprofileEncode({
    required String pubkey,
    List<String> relays = const [],
  }) {
    final entries = <TLVEntry>[
      TLVEntry(
        type: TLV.typeSpecial,
        value: Uint8List.fromList(hex.decode(pubkey)),
      ),
      for (final relay in relays)
        TLVEntry(
          type: TLV.typeRelay,
          value: Uint8List.fromList(utf8.encode(relay)),
        ),
    ];
    return Bech32.encode('nprofile', TLV.encode(entries));
  }

  /// Decode an nprofile string.
  static NProfile nprofileDecode(String nprofile) {
    final decoded = Bech32.decode(nprofile);
    if (decoded.hrp != 'nprofile') {
      throw FormatException('Expected nprofile prefix, got ${decoded.hrp}');
    }

    final entries = TLV.decode(decoded.data);
    final special = TLV.getFirstEntry(entries, TLV.typeSpecial);
    if (special == null) {
      throw FormatException('nprofile missing pubkey (type 0)');
    }

    final relays = TLV
        .getEntriesByType(entries, TLV.typeRelay)
        .map((e) => e.stringValue)
        .toList();

    return NProfile(pubkey: hex.encode(special.value), relays: relays);
  }

  /// Encode an event identifier with optional relay hints and author.
  static String neventEncode({
    required String eventId,
    List<String> relays = const [],
    String? author,
    int? kind,
  }) {
    final entries = <TLVEntry>[
      TLVEntry(
        type: TLV.typeSpecial,
        value: Uint8List.fromList(hex.decode(eventId)),
      ),
      for (final relay in relays)
        TLVEntry(
          type: TLV.typeRelay,
          value: Uint8List.fromList(utf8.encode(relay)),
        ),
      if (author != null)
        TLVEntry(
          type: TLV.typeAuthor,
          value: Uint8List.fromList(hex.decode(author)),
        ),
      if (kind != null) TLVEntry(type: TLV.typeKind, value: _encodeInt32(kind)),
    ];
    return Bech32.encode('nevent', TLV.encode(entries));
  }

  /// Decode an nevent string.
  static NEvent neventDecode(String nevent) {
    final decoded = Bech32.decode(nevent);
    if (decoded.hrp != 'nevent') {
      throw FormatException('Expected nevent prefix, got ${decoded.hrp}');
    }

    final entries = TLV.decode(decoded.data);
    final special = TLV.getFirstEntry(entries, TLV.typeSpecial);
    if (special == null) {
      throw FormatException('nevent missing event ID (type 0)');
    }

    final relays = TLV
        .getEntriesByType(entries, TLV.typeRelay)
        .map((e) => e.stringValue)
        .toList();

    final authorEntry = TLV.getFirstEntry(entries, TLV.typeAuthor);
    final kindEntry = TLV.getFirstEntry(entries, TLV.typeKind);

    return NEvent(
      eventId: hex.encode(special.value),
      relays: relays,
      author: authorEntry != null ? hex.encode(authorEntry.value) : null,
      kind: kindEntry?.intValue,
    );
  }

  /// Encode an addressable event coordinate.
  static String naddrEncode({
    required String identifier,
    required String pubkey,
    required int kind,
    List<String> relays = const [],
  }) {
    final entries = <TLVEntry>[
      TLVEntry(
        type: TLV.typeSpecial,
        value: Uint8List.fromList(utf8.encode(identifier)),
      ),
      for (final relay in relays)
        TLVEntry(
          type: TLV.typeRelay,
          value: Uint8List.fromList(utf8.encode(relay)),
        ),
      TLVEntry(
        type: TLV.typeAuthor,
        value: Uint8List.fromList(hex.decode(pubkey)),
      ),
      TLVEntry(type: TLV.typeKind, value: _encodeInt32(kind)),
    ];
    return Bech32.encode('naddr', TLV.encode(entries));
  }

  /// Decode an naddr string.
  static NAddr naddrDecode(String naddr) {
    final decoded = Bech32.decode(naddr);
    if (decoded.hrp != 'naddr') {
      throw FormatException('Expected naddr prefix, got ${decoded.hrp}');
    }

    final entries = TLV.decode(decoded.data);
    final special = TLV.getFirstEntry(entries, TLV.typeSpecial);
    if (special == null) {
      throw FormatException('naddr missing identifier (type 0)');
    }

    final relays = TLV
        .getEntriesByType(entries, TLV.typeRelay)
        .map((e) => e.stringValue)
        .toList();

    final authorEntry = TLV.getFirstEntry(entries, TLV.typeAuthor);
    if (authorEntry == null) {
      throw FormatException('naddr missing author (type 2)');
    }

    final kindEntry = TLV.getFirstEntry(entries, TLV.typeKind);
    if (kindEntry == null) {
      throw FormatException('naddr missing kind (type 3)');
    }

    return NAddr(
      identifier: special.stringValue,
      pubkey: hex.encode(authorEntry.value),
      kind: kindEntry.intValue,
      relays: relays,
    );
  }

  // ============================================================
  // Universal decode
  // ============================================================

  /// Decode any NIP-19 encoded string, returning the appropriate type.
  static Nip19Data decodeBech32(String bech32String) {
    final lower = bech32String.toLowerCase();

    if (lower.startsWith('npub1')) {
      return Nip19Npub(npubDecode(lower));
    } else if (lower.startsWith('nsec1')) {
      return Nip19Nsec(nsecDecode(lower));
    } else if (lower.startsWith('note1')) {
      return Nip19Note(noteDecode(lower));
    } else if (lower.startsWith('nprofile1')) {
      return Nip19NProfile(nprofileDecode(lower));
    } else if (lower.startsWith('nevent1')) {
      return Nip19NEvent(neventDecode(lower));
    } else if (lower.startsWith('naddr1')) {
      return Nip19NAddr(naddrDecode(lower));
    }

    throw FormatException('Unknown NIP-19 prefix: $bech32String');
  }

  static Uint8List _encodeInt32(int value) {
    final bytes = Uint8List(4);
    bytes[0] = (value >> 24) & 0xff;
    bytes[1] = (value >> 16) & 0xff;
    bytes[2] = (value >> 8) & 0xff;
    bytes[3] = value & 0xff;
    return bytes;
  }
}

// ============================================================
// Decoded data types
// ============================================================

/// Decoded nprofile data.
class NProfile {
  final String pubkey;
  final List<String> relays;

  const NProfile({required this.pubkey, this.relays = const []});
}

/// Decoded nevent data.
class NEvent {
  final String eventId;
  final List<String> relays;
  final String? author;
  final int? kind;

  const NEvent({
    required this.eventId,
    this.relays = const [],
    this.author,
    this.kind,
  });
}

/// Decoded naddr data.
class NAddr {
  final String identifier;
  final String pubkey;
  final int kind;
  final List<String> relays;

  const NAddr({
    required this.identifier,
    required this.pubkey,
    required this.kind,
    this.relays = const [],
  });
}

/// Universal decoded NIP-19 result.
sealed class Nip19Data {}

class Nip19Npub extends Nip19Data {
  final String pubkey;
  Nip19Npub(this.pubkey);
}

class Nip19Nsec extends Nip19Data {
  final String privateKey;
  Nip19Nsec(this.privateKey);
}

class Nip19Note extends Nip19Data {
  final String eventId;
  Nip19Note(this.eventId);
}

class Nip19NProfile extends Nip19Data {
  final NProfile profile;
  Nip19NProfile(this.profile);
}

class Nip19NEvent extends Nip19Data {
  final NEvent event;
  Nip19NEvent(this.event);
}

class Nip19NAddr extends Nip19Data {
  final NAddr addr;
  Nip19NAddr(this.addr);
}
