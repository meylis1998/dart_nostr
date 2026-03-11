import 'dart:convert';

import '../core/event.dart';
import '../core/event_kind.dart';
import '../crypto/nip44.dart';

/// NIP-46: Nostr Remote Signing (Nostr Connect).
///
/// Enables remote signing of events via a signer application,
/// allowing key separation between client and signer.
class Nip46 {
  const Nip46._();

  /// Supported NIP-46 methods.
  static const String methodConnect = 'connect';
  static const String methodSignEvent = 'sign_event';
  static const String methodGetPublicKey = 'get_public_key';
  static const String methodNip04Encrypt = 'nip04_encrypt';
  static const String methodNip04Decrypt = 'nip04_decrypt';
  static const String methodNip44Encrypt = 'nip44_encrypt';
  static const String methodNip44Decrypt = 'nip44_decrypt';
  static const String methodPing = 'ping';

  /// Create a NIP-46 request event.
  ///
  /// [clientPrivateKey] is the client's ephemeral private key.
  /// [signerPubkey] is the signer's public key.
  /// [method] is the RPC method name.
  /// [params] are the method parameters.
  static Event createRequest({
    required String clientPrivateKey,
    required String signerPubkey,
    required String id,
    required String method,
    List<String> params = const [],
  }) {
    final request = jsonEncode({'id': id, 'method': method, 'params': params});

    final encrypted = Nip44.encrypt(clientPrivateKey, signerPubkey, request);

    return Event.sign(
      kind: EventKind.nostrConnectRequest,
      content: encrypted,
      tags: [
        ['p', signerPubkey],
      ],
      privateKey: clientPrivateKey,
    );
  }

  /// Create a NIP-46 response event.
  static Event createResponse({
    required String signerPrivateKey,
    required String clientPubkey,
    required String id,
    String? result,
    String? error,
  }) {
    final response = jsonEncode({
      'id': id,
      if (result != null) 'result': result,
      if (error != null) 'error': error,
    });

    final encrypted = Nip44.encrypt(signerPrivateKey, clientPubkey, response);

    return Event.sign(
      kind: EventKind.nostrConnectResponse,
      content: encrypted,
      tags: [
        ['p', clientPubkey],
      ],
      privateKey: signerPrivateKey,
    );
  }

  /// Decrypt a NIP-46 request.
  static Nip46Request decryptRequest({
    required String signerPrivateKey,
    required Event requestEvent,
  }) {
    final decrypted = Nip44.decrypt(
      signerPrivateKey,
      requestEvent.pubkey,
      requestEvent.content,
    );
    final json = jsonDecode(decrypted) as Map<String, dynamic>;

    return Nip46Request(
      id: json['id'] as String,
      method: json['method'] as String,
      params:
          (json['params'] as List?)?.map((e) => e.toString()).toList() ?? [],
    );
  }

  /// Decrypt a NIP-46 response.
  static Nip46Response decryptResponse({
    required String clientPrivateKey,
    required Event responseEvent,
  }) {
    final decrypted = Nip44.decrypt(
      clientPrivateKey,
      responseEvent.pubkey,
      responseEvent.content,
    );
    final json = jsonDecode(decrypted) as Map<String, dynamic>;

    return Nip46Response(
      id: json['id'] as String,
      result: json['result'] as String?,
      error: json['error'] as String?,
    );
  }

  /// Parse a `nostrconnect://` or `bunker://` connection URI.
  static Nip46ConnectionUri? parseConnectionUri(String uri) {
    try {
      if (uri.startsWith('nostrconnect://')) {
        final parsed = Uri.parse(uri);
        return Nip46ConnectionUri(
          pubkey: parsed.host,
          relays: parsed.queryParametersAll['relay'] ?? [],
          secret: parsed.queryParameters['secret'],
          name: parsed.queryParameters['name'],
        );
      } else if (uri.startsWith('bunker://')) {
        final parsed = Uri.parse(uri);
        return Nip46ConnectionUri(
          pubkey: parsed.host,
          relays: parsed.queryParametersAll['relay'] ?? [],
          secret: parsed.queryParameters['secret'],
          name: parsed.queryParameters['name'],
        );
      }
      return null;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}

/// A NIP-46 RPC request.
class Nip46Request {
  final String id;
  final String method;
  final List<String> params;

  const Nip46Request({
    required this.id,
    required this.method,
    this.params = const [],
  });
}

/// A NIP-46 RPC response.
class Nip46Response {
  final String id;
  final String? result;
  final String? error;

  const Nip46Response({required this.id, this.result, this.error});

  bool get isSuccess => error == null;
}

/// A NIP-46 connection URI.
class Nip46ConnectionUri {
  final String pubkey;
  final List<String> relays;
  final String? secret;
  final String? name;

  const Nip46ConnectionUri({
    required this.pubkey,
    this.relays = const [],
    this.secret,
    this.name,
  });
}
