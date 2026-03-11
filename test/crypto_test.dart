import 'package:nostr_nips/nostr_nips.dart';
import 'package:test/test.dart';

void main() {
  late KeyPair alice;
  late KeyPair bob;

  setUp(() {
    alice = KeyPair.generate();
    bob = KeyPair.generate();
  });

  group('Signer & Verifier', () {
    test('sign and verify round-trip', () {
      final message = 'a' * 64; // 32-byte hex message
      final sig = Signer.sign(alice.privateKey, message);
      expect(sig.length, 128);
      expect(Verifier.verify(alice.publicKey, message, sig), isTrue);
    });

    test('verify fails with wrong public key', () {
      final message = 'b' * 64;
      final sig = Signer.sign(alice.privateKey, message);
      expect(Verifier.verify(bob.publicKey, message, sig), isFalse);
    });

    test('verifyEvent validates event signature', () {
      final event = Event.sign(
        kind: 1,
        content: 'test',
        privateKey: alice.privateKey,
      );
      expect(Verifier.verifyEvent(event), isTrue);
    });
  });

  group('NIP-04 Encryption', () {
    test('encrypt and decrypt round-trip', () {
      final plaintext = 'Hello from NIP-04!';
      final encrypted = Nip04.encrypt(
        alice.privateKey,
        bob.publicKey,
        plaintext,
      );

      expect(encrypted.contains('?iv='), isTrue);

      final decrypted = Nip04.decrypt(
        bob.privateKey,
        alice.publicKey,
        encrypted,
      );
      expect(decrypted, plaintext);
    });

    test(
      'decrypt with sender keys also works (shared secret is symmetric)',
      () {
        final plaintext = 'Symmetric test';
        final encrypted = Nip04.encrypt(
          alice.privateKey,
          bob.publicKey,
          plaintext,
        );
        final decrypted = Nip04.decrypt(
          alice.privateKey,
          bob.publicKey,
          encrypted,
        );
        expect(decrypted, plaintext);
      },
    );

    test('encrypts different ciphertexts each time (random IV)', () {
      final plaintext = 'Same message';
      final c1 = Nip04.encrypt(alice.privateKey, bob.publicKey, plaintext);
      final c2 = Nip04.encrypt(alice.privateKey, bob.publicKey, plaintext);
      expect(c1, isNot(c2));
    });

    test('handles empty plaintext', () {
      final encrypted = Nip04.encrypt(alice.privateKey, bob.publicKey, '');
      final decrypted = Nip04.decrypt(
        bob.privateKey,
        alice.publicKey,
        encrypted,
      );
      expect(decrypted, '');
    });

    test('handles unicode content', () {
      final plaintext = 'Hello 🌍 こんにちは';
      final encrypted = Nip04.encrypt(
        alice.privateKey,
        bob.publicKey,
        plaintext,
      );
      final decrypted = Nip04.decrypt(
        bob.privateKey,
        alice.publicKey,
        encrypted,
      );
      expect(decrypted, plaintext);
    });
  });

  group('NIP-44 Encryption', () {
    test('encrypt and decrypt round-trip', () {
      final plaintext = 'Hello from NIP-44!';
      final encrypted = Nip44.encrypt(
        alice.privateKey,
        bob.publicKey,
        plaintext,
      );
      final decrypted = Nip44.decrypt(
        bob.privateKey,
        alice.publicKey,
        encrypted,
      );
      expect(decrypted, plaintext);
    });

    test('decrypt with sender keys (symmetric shared secret)', () {
      final plaintext = 'Symmetric NIP-44';
      final encrypted = Nip44.encrypt(
        alice.privateKey,
        bob.publicKey,
        plaintext,
      );
      final decrypted = Nip44.decrypt(
        alice.privateKey,
        bob.publicKey,
        encrypted,
      );
      expect(decrypted, plaintext);
    });

    test('encrypts different ciphertexts each time (random nonce)', () {
      final plaintext = 'Same message again';
      final c1 = Nip44.encrypt(alice.privateKey, bob.publicKey, plaintext);
      final c2 = Nip44.encrypt(alice.privateKey, bob.publicKey, plaintext);
      expect(c1, isNot(c2));
    });

    test('getConversationKey is deterministic', () {
      final k1 = Nip44.getConversationKey(alice.privateKey, bob.publicKey);
      final k2 = Nip44.getConversationKey(alice.privateKey, bob.publicKey);
      expect(k1, k2);
    });

    test('conversation key is symmetric', () {
      final k1 = Nip44.getConversationKey(alice.privateKey, bob.publicKey);
      final k2 = Nip44.getConversationKey(bob.privateKey, alice.publicKey);
      expect(k1, k2);
    });

    test('encryptWithConversationKey round-trip', () {
      final convKey = Nip44.getConversationKey(alice.privateKey, bob.publicKey);
      final plaintext = 'Using conversation key directly';
      final encrypted = Nip44.encryptWithConversationKey(convKey, plaintext);
      final decrypted = Nip44.decryptWithConversationKey(convKey, encrypted);
      expect(decrypted, plaintext);
    });

    test('handles longer messages', () {
      final plaintext = 'A' * 1000;
      final encrypted = Nip44.encrypt(
        alice.privateKey,
        bob.publicKey,
        plaintext,
      );
      final decrypted = Nip44.decrypt(
        bob.privateKey,
        alice.publicKey,
        encrypted,
      );
      expect(decrypted, plaintext);
    });

    test('handles unicode content', () {
      final plaintext = '🔐 Encrypted with NIP-44 暗号化';
      final encrypted = Nip44.encrypt(
        alice.privateKey,
        bob.publicKey,
        plaintext,
      );
      final decrypted = Nip44.decrypt(
        bob.privateKey,
        alice.publicKey,
        encrypted,
      );
      expect(decrypted, plaintext);
    });
  });

  group('NIP-06 Key Derivation', () {
    test('generate mnemonic produces valid 12 words', () {
      final mnemonic = KeyDerivation.generateMnemonic();
      final words = mnemonic.split(' ');
      expect(words.length, 12);
      expect(KeyDerivation.validateMnemonic(mnemonic), isTrue);
    });

    test('generate mnemonic with 256 bits produces 24 words', () {
      final mnemonic = KeyDerivation.generateMnemonic(strength: 256);
      final words = mnemonic.split(' ');
      expect(words.length, 24);
      expect(KeyDerivation.validateMnemonic(mnemonic), isTrue);
    });

    test('validate mnemonic rejects invalid input', () {
      expect(
        KeyDerivation.validateMnemonic('invalid mnemonic phrase'),
        isFalse,
      );
      expect(KeyDerivation.validateMnemonic(''), isFalse);
    });

    test('deriveKeyPair produces valid keypair', () {
      final mnemonic = KeyDerivation.generateMnemonic();
      final kp = KeyDerivation.deriveKeyPair(mnemonic);
      expect(kp.privateKey.length, 64);
      expect(kp.publicKey.length, 64);
      expect(KeyPair.isValidPrivateKey(kp.privateKey), isTrue);
    });

    test('deriveKeyPair is deterministic', () {
      final mnemonic = KeyDerivation.generateMnemonic();
      final kp1 = KeyDerivation.deriveKeyPair(mnemonic);
      final kp2 = KeyDerivation.deriveKeyPair(mnemonic);
      expect(kp1.privateKey, kp2.privateKey);
      expect(kp1.publicKey, kp2.publicKey);
    });

    test('different account indices produce different keys', () {
      final mnemonic = KeyDerivation.generateMnemonic();
      final kp0 = KeyDerivation.deriveKeyPair(mnemonic, accountIndex: 0);
      final kp1 = KeyDerivation.deriveKeyPair(mnemonic, accountIndex: 1);
      expect(kp0.privateKey, isNot(kp1.privateKey));
    });

    test('deriveKeyPairs produces multiple valid keypairs', () {
      final mnemonic = KeyDerivation.generateMnemonic();
      final pairs = KeyDerivation.deriveKeyPairs(mnemonic, count: 3);
      expect(pairs.length, 3);
      for (final kp in pairs) {
        expect(kp.privateKey.length, 64);
        expect(KeyPair.isValidPrivateKey(kp.privateKey), isTrue);
      }
      // All different
      expect(pairs[0].privateKey, isNot(pairs[1].privateKey));
      expect(pairs[1].privateKey, isNot(pairs[2].privateKey));
    });

    test('derived key can sign and verify events', () {
      final mnemonic = KeyDerivation.generateMnemonic();
      final kp = KeyDerivation.deriveKeyPair(mnemonic);
      final event = Event.sign(
        kind: 1,
        content: 'From mnemonic',
        privateKey: kp.privateKey,
      );
      expect(event.verify(), isTrue);
      expect(event.pubkey, kp.publicKey);
    });
  });

  group('NIP-49 Private Key Encryption (ncryptsec)', () {
    test('encrypt and decrypt round-trip', () {
      final kp = KeyPair.generate();
      final password = 'correct horse battery staple';

      final ncryptsec = Nip49.encrypt(
        privateKeyHex: kp.privateKey,
        password: password,
        logN: 8, // Low for testing speed
      );

      expect(ncryptsec.startsWith('ncryptsec1'), isTrue);

      final decrypted = Nip49.decrypt(ncryptsec: ncryptsec, password: password);
      expect(decrypted, kp.privateKey);
    });

    test('wrong password fails to decrypt', () {
      final kp = KeyPair.generate();
      final ncryptsec = Nip49.encrypt(
        privateKeyHex: kp.privateKey,
        password: 'right password',
        logN: 8,
      );

      expect(
        () => Nip49.decrypt(ncryptsec: ncryptsec, password: 'wrong password'),
        throwsA(anything),
      );
    });

    test('key security levels', () {
      final kp = KeyPair.generate();

      for (final sec in KeySecurity.values) {
        final ncryptsec = Nip49.encrypt(
          privateKeyHex: kp.privateKey,
          password: 'test',
          logN: 8,
          keySecurity: sec,
        );
        final decrypted = Nip49.decrypt(ncryptsec: ncryptsec, password: 'test');
        expect(decrypted, kp.privateKey);
      }
    });

    test('produces different ciphertexts each time', () {
      final kp = KeyPair.generate();
      final c1 = Nip49.encrypt(
        privateKeyHex: kp.privateKey,
        password: 'test',
        logN: 8,
      );
      final c2 = Nip49.encrypt(
        privateKeyHex: kp.privateKey,
        password: 'test',
        logN: 8,
      );
      expect(c1, isNot(c2));
    });

    test('NFKC normalization ensures equivalent passwords work', () {
      final kp = KeyPair.generate();
      // Composed form: "café" with U+00E9 (precomposed é)
      const composed = 'caf\u00e9';
      // Decomposed form: "café" with e + U+0301 (combining acute accent)
      const decomposed = 'cafe\u0301';

      // They are different raw strings
      expect(composed, isNot(decomposed));

      final ncryptsec = Nip49.encrypt(
        privateKeyHex: kp.privateKey,
        password: composed,
        logN: 8,
      );

      // Decrypt with the decomposed form should succeed
      final decrypted = Nip49.decrypt(
        ncryptsec: ncryptsec,
        password: decomposed,
      );
      expect(decrypted, kp.privateKey);
    });

    test('ligature normalization works', () {
      final kp = KeyPair.generate();
      // U+FB01 is the "fi" ligature
      const ligature = 'of\ufb01ce';
      // Plain ASCII "office"
      const plain = 'office';

      // They are different raw strings
      expect(ligature, isNot(plain));

      final ncryptsec = Nip49.encrypt(
        privateKeyHex: kp.privateKey,
        password: ligature,
        logN: 8,
      );

      // Decrypt with plain ASCII form should succeed after NFKC normalization
      final decrypted = Nip49.decrypt(ncryptsec: ncryptsec, password: plain);
      expect(decrypted, kp.privateKey);
    });
  });
}
