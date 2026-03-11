import '../core/event.dart';

/// NIP-55: Android Signer Application.
///
/// Defines the protocol for communicating with external signer apps
/// on Android via Intents. The actual Android Intent handling requires
/// Flutter platform channels — this file provides the protocol definition
/// and data models.
class Nip55 {
  const Nip55._();

  // Intent method names
  static const String methodGetPublicKey = 'get_public_key';
  static const String methodSignEvent = 'sign_event';
  static const String methodNip04Encrypt = 'nip04_encrypt';
  static const String methodNip04Decrypt = 'nip04_decrypt';
  static const String methodNip44Encrypt = 'nip44_encrypt';
  static const String methodNip44Decrypt = 'nip44_decrypt';
  static const String methodDecryptZapEvent = 'decrypt_zap_event';

  /// Build an intent URI for the Android signer.
  static String buildIntentUri({
    required String method,
    String content = '',
    String? pubkey,
    String? currentUser,
    String? id,
  }) {
    final params = <String, String>{
      'type': method,
      if (pubkey != null) 'pubkey': pubkey,
      if (currentUser != null) 'current_user': currentUser,
      if (id != null) 'id': id,
    };

    final query = params.entries
        .map(
          (e) =>
              '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}',
        )
        .join('&');

    return 'nostrsigner:$content?$query';
  }

  /// Build a permissions JSON list for the signer.
  static List<Map<String, dynamic>> buildPermissions(
    List<SignerPermission> permissions,
  ) {
    return permissions
        .map((p) => {'type': p.method, if (p.kind != null) 'kind': p.kind})
        .toList();
  }
}

/// Abstract interface for external Nostr signers (NIP-55 / NIP-07).
abstract class ExternalNostrSigner {
  Future<String> getPublicKey();
  Future<Event> signEvent(Event unsignedEvent);
  Future<String> nip04Encrypt(String pubkey, String plaintext);
  Future<String> nip04Decrypt(String pubkey, String ciphertext);
  Future<String> nip44Encrypt(String pubkey, String plaintext);
  Future<String> nip44Decrypt(String pubkey, String ciphertext);
}

/// A permission entry for the Android signer.
class SignerPermission {
  final String method;
  final int? kind;

  const SignerPermission({required this.method, this.kind});
}
