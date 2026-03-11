/// Base exception for all dart_nostr errors.
///
/// All specific exception types extend this class, allowing
/// callers to catch all Nostr-related errors with a single handler.
class NostrException implements Exception {
  final String message;
  final Object? cause;

  const NostrException(this.message, {this.cause});

  @override
  String toString() => 'NostrException: $message';
}

/// Thrown when a relay connection fails or times out.
class RelayConnectionException extends NostrException {
  final String relayUrl;

  const RelayConnectionException(
    super.message, {
    required this.relayUrl,
    super.cause,
  });

  @override
  String toString() => 'RelayConnectionException($relayUrl): $message';
}

/// Base class for cryptographic operation failures.
class CryptographicException extends NostrException {
  const CryptographicException(super.message, {super.cause});

  @override
  String toString() => 'CryptographicException: $message';
}

/// Thrown when encryption fails (NIP-04, NIP-44, NIP-49).
class EncryptionException extends CryptographicException {
  const EncryptionException(super.message, {super.cause});

  @override
  String toString() => 'EncryptionException: $message';
}

/// Thrown when decryption fails (NIP-04, NIP-44, NIP-49).
class DecryptionException extends CryptographicException {
  const DecryptionException(super.message, {super.cause});

  @override
  String toString() => 'DecryptionException: $message';
}

/// Base class for data validation errors.
class ValidationException extends NostrException {
  const ValidationException(super.message, {super.cause});

  @override
  String toString() => 'ValidationException: $message';
}

/// Thrown when a private or public key is invalid.
class InvalidKeyException extends ValidationException {
  const InvalidKeyException(super.message, {super.cause});

  @override
  String toString() => 'InvalidKeyException: $message';
}

/// Thrown when an event is malformed or fails verification.
class InvalidEventException extends ValidationException {
  const InvalidEventException(super.message, {super.cause});

  @override
  String toString() => 'InvalidEventException: $message';
}

/// Thrown when an HTTP or network request fails.
class NetworkException extends NostrException {
  final int? statusCode;
  final String? url;

  const NetworkException(
    super.message, {
    this.statusCode,
    this.url,
    super.cause,
  });

  @override
  String toString() {
    final parts = ['NetworkException: $message'];
    if (statusCode != null) parts.add('status: $statusCode');
    if (url != null) parts.add('url: $url');
    return parts.join(', ');
  }
}

/// Thrown when parsing Nostr data fails (bech32, NIP-19, relay messages, JSON).
class NostrParseException extends NostrException {
  const NostrParseException(super.message, {super.cause});

  @override
  String toString() => 'NostrParseException: $message';
}
