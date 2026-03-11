import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../core/event.dart';

/// NIP-13: Proof of Work.
///
/// Adds proof-of-work to events by finding a nonce that produces
/// an event ID with a specified number of leading zero bits.
class Nip13 {
  const Nip13._();

  /// Calculate the number of leading zero bits in an event ID.
  static int countLeadingZeroBits(String eventIdHex) {
    var count = 0;
    for (var i = 0; i < eventIdHex.length; i++) {
      final nibble = int.parse(eventIdHex[i], radix: 16);
      if (nibble == 0) {
        count += 4;
      } else {
        // Count leading zeros in this nibble
        if (nibble < 2)
          count += 3;
        else if (nibble < 4)
          count += 2;
        else if (nibble < 8)
          count += 1;
        break;
      }
    }
    return count;
  }

  /// Check if an event meets a minimum proof-of-work difficulty.
  static bool verifyDifficulty(Event event, int minDifficulty) {
    return countLeadingZeroBits(event.id) >= minDifficulty;
  }

  /// Check if an event has a committed difficulty target and meets it.
  static bool verifyCommittedDifficulty(Event event) {
    final nonceTag = event.getFirstTagValue('nonce');
    if (nonceTag == null) return false;

    final nonceTags = event.getTagsByName('nonce');
    if (nonceTags.isEmpty || nonceTags[0].length < 3) return false;

    final targetDifficulty = int.tryParse(nonceTags[0][2]);
    if (targetDifficulty == null) return false;

    return countLeadingZeroBits(event.id) >= targetDifficulty;
  }

  /// Mine proof-of-work for an event.
  ///
  /// Tries different nonce values until the event ID has at least
  /// [targetDifficulty] leading zero bits.
  ///
  /// Returns the tags including the nonce tag, or null if [maxAttempts]
  /// is reached without finding a valid nonce.
  static List<List<String>>? mineEvent({
    required String pubkey,
    required int kind,
    required String content,
    required int targetDifficulty,
    List<List<String>> tags = const [],
    int? createdAt,
    int maxAttempts = 10000000,
  }) {
    final timestamp =
        createdAt ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;

    for (var nonce = 0; nonce < maxAttempts; nonce++) {
      final eventTags = [
        ...tags,
        ['nonce', nonce.toString(), targetDifficulty.toString()],
      ];

      final serialized = jsonEncode([
        0,
        pubkey,
        timestamp,
        kind,
        eventTags,
        content,
      ]);
      final hash = sha256.convert(utf8.encode(serialized)).toString();

      if (countLeadingZeroBits(hash) >= targetDifficulty) {
        return eventTags;
      }
    }

    return null;
  }

  /// Generate an event with proof-of-work.
  ///
  /// Mines a valid nonce and signs the event.
  static Event? generateWithPow({
    required String privateKey,
    required String pubkey,
    required int kind,
    required String content,
    required int targetDifficulty,
    List<List<String>> tags = const [],
    int maxAttempts = 10000000,
  }) {
    final createdAt = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    final minedTags = mineEvent(
      pubkey: pubkey,
      kind: kind,
      content: content,
      targetDifficulty: targetDifficulty,
      tags: tags,
      createdAt: createdAt,
      maxAttempts: maxAttempts,
    );

    if (minedTags == null) return null;

    return Event.sign(
      kind: kind,
      content: content,
      tags: minedTags,
      privateKey: privateKey,
      createdAt: createdAt,
    );
  }
}
