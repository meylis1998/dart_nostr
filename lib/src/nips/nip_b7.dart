import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../core/event.dart';

/// NIP-B7: Blossom (Blobs Stored Simply on Mediaservers).
///
/// Simple blob storage using content-addressed SHA-256 hashes.
/// Users publish their preferred server list as kind 10063.
class NipB7 {
  const NipB7._();

  static const int serverListKind = 10063;

  /// Create a user's Blossom server list event (kind 10063).
  static Event createServerList({
    required String privateKey,
    required List<String> serverUrls,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      for (final url in serverUrls) ['server', url],
      ...additionalTags,
    ];

    return Event.sign(
      kind: serverListKind,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse server URLs from a server list event.
  static List<String> parseServerList(Event event) {
    return event
        .getTagsByName('server')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();
  }

  /// Construct a blob URL.
  static String constructBlobUrl(
    String serverUrl,
    String sha256Hex, {
    String? extension,
  }) {
    final base = serverUrl.endsWith('/') ? serverUrl : '$serverUrl/';
    final ext = extension != null ? '.$extension' : '';
    return '$base$sha256Hex$ext';
  }

  /// Verify a blob's SHA-256 hash.
  static bool verifySha256(Uint8List data, String expectedHash) {
    final hash = sha256.convert(data).toString();
    return hash == expectedHash.toLowerCase();
  }

  /// Compute SHA-256 hash of blob data.
  static String computeSha256(Uint8List data) {
    return sha256.convert(data).toString();
  }
}
