import 'dart:convert';
import 'dart:math';

import 'package:bip340/bip340.dart' as bip340;
import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';

/// Represents a Nostr event as defined by NIP-01.
///
/// Events are the fundamental data structure in Nostr. Each event contains
/// a kind, content, tags, and is cryptographically signed by its author.
class Event {
  /// 32-byte lowercase hex SHA256 of the serialized event data.
  final String id;

  /// 32-byte lowercase hex public key of the event creator.
  final String pubkey;

  /// Unix timestamp in seconds.
  final int createdAt;

  /// Event kind integer (0-65535).
  final int kind;

  /// Array of tag arrays.
  final List<List<String>> tags;

  /// Arbitrary string content.
  final String content;

  /// 64-byte lowercase hex Schnorr signature of the event id.
  final String sig;

  const Event({
    required this.id,
    required this.pubkey,
    required this.createdAt,
    required this.kind,
    required this.tags,
    required this.content,
    required this.sig,
  });

  /// Create and sign a new event.
  factory Event.sign({
    required int kind,
    required String content,
    required String privateKey,
    List<List<String>> tags = const [],
    int? createdAt,
  }) {
    final pubkey = bip340.getPublicKey(privateKey);
    final timestamp =
        createdAt ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final id = _computeId(pubkey, timestamp, kind, tags, content);
    final aux = hex.encode(
      List<int>.generate(32, (_) => Random.secure().nextInt(256)),
    );
    final sig = bip340.sign(privateKey, id, aux);

    return Event(
      id: id,
      pubkey: pubkey,
      createdAt: timestamp,
      kind: kind,
      tags: tags,
      content: content,
      sig: sig,
    );
  }

  /// Create an unsigned event (for use with NIP-46 remote signing, etc).
  factory Event.unsigned({
    required int kind,
    required String content,
    required String pubkey,
    List<List<String>> tags = const [],
    int? createdAt,
  }) {
    final timestamp =
        createdAt ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final id = _computeId(pubkey, timestamp, kind, tags, content);

    return Event(
      id: id,
      pubkey: pubkey,
      createdAt: timestamp,
      kind: kind,
      tags: tags,
      content: content,
      sig: '',
    );
  }

  /// Sign an existing unsigned event with the given private key.
  ///
  /// Useful for NIP-46 remote signing flows where an unsigned event is
  /// created first, then signed separately.
  factory Event.fromUnsigned(Event unsignedEvent, String privateKey) {
    return Event.sign(
      kind: unsignedEvent.kind,
      content: unsignedEvent.content,
      tags: unsignedEvent.tags,
      privateKey: privateKey,
      createdAt: unsignedEvent.createdAt,
    );
  }

  /// Return a new copy of this event signed with the given private key.
  ///
  /// Re-computes the pubkey, id, and signature. Useful when an event
  /// needs to be re-signed by a different key.
  Event withNewSignature(String privateKey) {
    return Event.fromUnsigned(this, privateKey);
  }

  /// Deserialize from a JSON map.
  factory Event.fromJson(Map<String, dynamic> json) {
    return Event(
      id: json['id'] as String,
      pubkey: json['pubkey'] as String,
      createdAt: json['created_at'] as int,
      kind: json['kind'] as int,
      tags: (json['tags'] as List)
          .map((t) => (t as List).map((e) => e.toString()).toList())
          .toList(),
      content: json['content'] as String,
      sig: (json['sig'] as String?) ?? '',
    );
  }

  /// Deserialize from a JSON string.
  factory Event.fromJsonString(String jsonString) {
    return Event.fromJson(jsonDecode(jsonString) as Map<String, dynamic>);
  }

  /// Serialize to a JSON map.
  Map<String, dynamic> toJson() => {
    'id': id,
    'pubkey': pubkey,
    'created_at': createdAt,
    'kind': kind,
    'tags': tags,
    'content': content,
    'sig': sig,
  };

  /// Serialize to a JSON string.
  String toJsonString() => jsonEncode(toJson());

  /// Verify the event signature using BIP-340 Schnorr verification.
  bool verify() {
    try {
      final expectedId = _computeId(pubkey, createdAt, kind, tags, content);
      if (id != expectedId) return false;
      return bip340.verify(pubkey, id, sig);
    } catch (_) {
      return false;
    }
  }

  /// Check if the event is a replaceable event (NIP-01).
  bool get isReplaceable =>
      kind == 0 || kind == 3 || (kind >= 10000 && kind < 20000);

  /// Check if the event is an ephemeral event (NIP-01).
  bool get isEphemeral => kind >= 20000 && kind < 30000;

  /// Check if the event is an addressable/parameterized replaceable event (NIP-01).
  bool get isAddressable => kind >= 30000 && kind < 40000;

  /// Check if the event is a regular event (NIP-01).
  bool get isRegular => !isReplaceable && !isEphemeral && !isAddressable;

  /// Get the d-tag value for addressable events.
  String? get dTag {
    for (final tag in tags) {
      if (tag.isNotEmpty && tag[0] == 'd') {
        return tag.length > 1 ? tag[1] : '';
      }
    }
    return null;
  }

  /// Get all tag values for a given tag name.
  List<List<String>> getTagsByName(String name) {
    return tags.where((t) => t.isNotEmpty && t[0] == name).toList();
  }

  /// Get the first tag value for a given tag name.
  String? getFirstTagValue(String name) {
    for (final tag in tags) {
      if (tag.isNotEmpty && tag[0] == name && tag.length > 1) {
        return tag[1];
      }
    }
    return null;
  }

  /// Get the NIP-01 addressable event coordinate: `<kind>:<pubkey>:<d-tag>`.
  String? get coordinate {
    if (!isAddressable) return null;
    return '$kind:$pubkey:${dTag ?? ''}';
  }

  /// Check if the event is expired (NIP-40).
  bool get isExpired {
    final expiration = getFirstTagValue('expiration');
    if (expiration == null) return false;
    final exp = int.tryParse(expiration);
    if (exp == null) return false;
    return DateTime.now().millisecondsSinceEpoch ~/ 1000 > exp;
  }

  /// Compute the event ID per NIP-01.
  static String _computeId(
    String pubkey,
    int createdAt,
    int kind,
    List<List<String>> tags,
    String content,
  ) {
    final serialized = jsonEncode([0, pubkey, createdAt, kind, tags, content]);
    final bytes = utf8.encode(serialized);
    final hash = sha256.convert(bytes);
    return hash.toString();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Event && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Event(id: $id, kind: $kind, pubkey: $pubkey)';
}
