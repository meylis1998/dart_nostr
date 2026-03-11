import 'dart:convert';

import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-98: HTTP Auth.
///
/// Kind 27235 events used as authorization tokens for HTTP requests
/// to servers that support Nostr-based authentication.
class Nip98 {
  const Nip98._();

  /// Create an HTTP auth event.
  ///
  /// [url] is the absolute URL being accessed.
  /// [method] is the HTTP method (GET, POST, etc).
  /// [payloadHash] is the SHA256 hash of the request body (for POST/PUT).
  static Event createAuthEvent({
    required String privateKey,
    required String url,
    required String method,
    String? payloadHash,
  }) {
    final tags = <List<String>>[
      ['u', url],
      ['method', method.toUpperCase()],
      if (payloadHash != null) ['payload', payloadHash],
    ];

    return Event.sign(
      kind: EventKind.httpAuth,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create the Authorization header value from an auth event.
  static String createAuthHeader(Event authEvent) {
    final encoded = base64.encode(utf8.encode(authEvent.toJsonString()));
    return 'Nostr $encoded';
  }

  /// Parse an Authorization header and extract the auth event.
  static Event? parseAuthHeader(String header) {
    if (!header.startsWith('Nostr ')) return null;
    try {
      final encoded = header.substring(6);
      final decoded = utf8.decode(base64.decode(encoded));
      return Event.fromJsonString(decoded);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// Validate an HTTP auth event.
  static bool validate(
    Event event, {
    required String expectedUrl,
    required String expectedMethod,
    String? expectedPayloadHash,
    int maxAgeSeconds = 60,
  }) {
    if (event.kind != EventKind.httpAuth) return false;

    final url = event.getFirstTagValue('u');
    final method = event.getFirstTagValue('method');
    final payload = event.getFirstTagValue('payload');

    if (url != expectedUrl) return false;
    if (method?.toUpperCase() != expectedMethod.toUpperCase()) return false;
    if (expectedPayloadHash != null && payload != expectedPayloadHash) {
      return false;
    }

    // Check timestamp freshness
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if ((now - event.createdAt).abs() > maxAgeSeconds) return false;

    return event.verify();
  }
}
