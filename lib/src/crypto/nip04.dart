import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:pointycastle/export.dart';

/// NIP-04: Encrypted Direct Messages (DEPRECATED — use NIP-17/NIP-44 instead).
///
/// Implements AES-256-CBC encryption with ECDH shared secret derivation
/// on secp256k1. This is the legacy encryption scheme.
///
/// Format: `<base64_ciphertext>?iv=<base64_iv>`
class Nip04 {
  const Nip04._();

  /// Encrypt a plaintext message.
  ///
  /// [privateKey] is the sender's private key (hex).
  /// [publicKey] is the recipient's public key (hex).
  /// [plaintext] is the message to encrypt.
  static String encrypt(String privateKey, String publicKey, String plaintext) {
    final sharedSecret = _computeSharedSecret(privateKey, publicKey);

    final random = Random.secure();
    final iv = Uint8List.fromList(
      List<int>.generate(16, (_) => random.nextInt(256)),
    );

    final key = Uint8List.fromList(sharedSecret);
    final cipher = CBCBlockCipher(AESEngine())
      ..init(true, ParametersWithIV(KeyParameter(key), iv));

    final plainBytes = _pkcs7Pad(utf8.encode(plaintext), 16);
    final encrypted = Uint8List(plainBytes.length);
    for (var offset = 0; offset < plainBytes.length; offset += 16) {
      cipher.processBlock(plainBytes, offset, encrypted, offset);
    }

    final cipherB64 = base64.encode(encrypted);
    final ivB64 = base64.encode(iv);
    return '$cipherB64?iv=$ivB64';
  }

  /// Decrypt a NIP-04 encrypted message.
  ///
  /// [privateKey] is the recipient's private key (hex).
  /// [publicKey] is the sender's public key (hex).
  /// [ciphertext] is the encrypted message in format `<base64>?iv=<base64>`.
  static String decrypt(
    String privateKey,
    String publicKey,
    String ciphertext,
  ) {
    final sharedSecret = _computeSharedSecret(privateKey, publicKey);

    final parts = ciphertext.split('?iv=');
    if (parts.length != 2) {
      throw FormatException('Invalid NIP-04 ciphertext format');
    }

    final encryptedBytes = base64.decode(parts[0]);
    final iv = base64.decode(parts[1]);

    final key = Uint8List.fromList(sharedSecret);
    final cipher = CBCBlockCipher(AESEngine())
      ..init(false, ParametersWithIV(KeyParameter(key), iv));

    final decrypted = Uint8List(encryptedBytes.length);
    for (var offset = 0; offset < encryptedBytes.length; offset += 16) {
      cipher.processBlock(encryptedBytes, offset, decrypted, offset);
    }

    return utf8.decode(_pkcs7Unpad(decrypted));
  }

  /// Compute shared secret using ECDH on secp256k1.
  static Uint8List _computeSharedSecret(String privateKey, String publicKey) {
    final params = ECDomainParameters('secp256k1');
    final d = BigInt.parse(privateKey, radix: 16);

    // Decode x-only public key: prepend 0x02 for compressed format
    final pubBytes = hex.decode('02$publicKey');
    final Q = params.curve.decodePoint(pubBytes);

    // ECDH: shared point = d * Q
    final sharedPoint = Q! * d;
    final sharedX = sharedPoint!.x!.toBigInteger()!;

    // Convert to 32 bytes
    final xHex = sharedX.toRadixString(16).padLeft(64, '0');
    return Uint8List.fromList(hex.decode(xHex));
  }

  /// PKCS7 padding.
  static Uint8List _pkcs7Pad(List<int> data, int blockSize) {
    final padLength = blockSize - (data.length % blockSize);
    final padded = Uint8List(data.length + padLength);
    padded.setAll(0, data);
    for (var i = data.length; i < padded.length; i++) {
      padded[i] = padLength;
    }
    return padded;
  }

  /// Remove PKCS7 padding.
  static Uint8List _pkcs7Unpad(Uint8List data) {
    if (data.isEmpty) throw FormatException('Cannot unpad empty data');
    final padLength = data.last;
    if (padLength == 0 || padLength > 16 || padLength > data.length) {
      throw FormatException('Invalid PKCS7 padding value: $padLength');
    }
    for (var i = data.length - padLength; i < data.length; i++) {
      if (data[i] != padLength) {
        throw FormatException('Invalid PKCS7 padding');
      }
    }
    return data.sublist(0, data.length - padLength);
  }
}
