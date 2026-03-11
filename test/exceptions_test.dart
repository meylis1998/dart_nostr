import 'package:dart_nostr/dart_nostr.dart';
import 'package:test/test.dart';

void main() {
  group('Exception Hierarchy', () {
    test('NostrException is caught by Exception', () {
      expect(
        () => throw const NostrException('test'),
        throwsA(isA<Exception>()),
      );
    });

    test('EncryptionException is caught by CryptographicException', () {
      expect(
        () => throw const EncryptionException('encrypt failed'),
        throwsA(isA<CryptographicException>()),
      );
    });

    test('DecryptionException is caught by CryptographicException', () {
      expect(
        () => throw const DecryptionException('decrypt failed'),
        throwsA(isA<CryptographicException>()),
      );
    });

    test('CryptographicException is caught by NostrException', () {
      expect(
        () => throw const CryptographicException('crypto error'),
        throwsA(isA<NostrException>()),
      );
    });

    test('InvalidKeyException is caught by ValidationException', () {
      expect(
        () => throw const InvalidKeyException('bad key'),
        throwsA(isA<ValidationException>()),
      );
    });

    test('InvalidEventException is caught by ValidationException', () {
      expect(
        () => throw const InvalidEventException('bad event'),
        throwsA(isA<ValidationException>()),
      );
    });

    test('ValidationException is caught by NostrException', () {
      expect(
        () => throw const ValidationException('invalid'),
        throwsA(isA<NostrException>()),
      );
    });

    test('NetworkException is caught by NostrException', () {
      expect(
        () => throw const NetworkException('network error'),
        throwsA(isA<NostrException>()),
      );
    });

    test('NostrParseException is caught by NostrException', () {
      expect(
        () => throw const NostrParseException('parse error'),
        throwsA(isA<NostrException>()),
      );
    });

    test('RelayConnectionException is caught by NostrException', () {
      expect(
        () => throw const RelayConnectionException(
          'timeout',
          relayUrl: 'wss://relay.example.com',
        ),
        throwsA(isA<NostrException>()),
      );
    });
  });

  group('Exception toString', () {
    test('NostrException toString', () {
      const e = NostrException('test message');
      expect(e.toString(), 'NostrException: test message');
    });

    test('RelayConnectionException toString includes URL', () {
      const e = RelayConnectionException(
        'timed out',
        relayUrl: 'wss://relay.damus.io',
      );
      expect(
        e.toString(),
        'RelayConnectionException(wss://relay.damus.io): timed out',
      );
    });

    test('NetworkException toString includes status and url', () {
      const e = NetworkException(
        'request failed',
        statusCode: 404,
        url: 'https://example.com',
      );
      expect(
        e.toString(),
        'NetworkException: request failed, status: 404, url: https://example.com',
      );
    });

    test('NetworkException toString without optional fields', () {
      const e = NetworkException('generic failure');
      expect(e.toString(), 'NetworkException: generic failure');
    });
  });

  group('Exception cause chaining', () {
    test('cause is preserved', () {
      const cause = FormatException('bad format');
      const e = NostrParseException('parse failed', cause: cause);
      expect(e.cause, same(cause));
    });

    test('cause defaults to null', () {
      const e = NostrException('no cause');
      expect(e.cause, isNull);
    });
  });
}
