import '../core/event.dart';

/// NIP-07: `window.nostr` Capability for Web Browsers.
///
/// Defines the interface that browser extensions (e.g., nos2x, Alby)
/// expose via `window.nostr` for key management and event signing.
///
/// For Flutter web, implement [Nip07Signer] using `dart:js_interop`.
abstract class Nip07Signer {
  /// Get the user's public key (hex).
  Future<String> getPublicKey();

  /// Sign an event and return it with the signature applied.
  Future<Event> signEvent(Event unsignedEvent);

  /// Encrypt plaintext using NIP-04 (deprecated, use NIP-44).
  Future<String> nip04Encrypt(String pubkey, String plaintext);

  /// Decrypt ciphertext using NIP-04 (deprecated, use NIP-44).
  Future<String> nip04Decrypt(String pubkey, String ciphertext);

  /// Encrypt plaintext using NIP-44.
  Future<String> nip44Encrypt(String pubkey, String plaintext);

  /// Decrypt ciphertext using NIP-44.
  Future<String> nip44Decrypt(String pubkey, String ciphertext);
}
