import 'dart:convert';

import 'package:bip340/bip340.dart' as bip340;
import 'package:crypto/crypto.dart';

import '../core/event.dart';

/// NIP-26: Delegated Event Signing (UNRECOMMENDED).
///
/// Allows a delegator to authorize a delegatee to sign events on their behalf,
/// with optional conditions (kind, time range).
@Deprecated('NIP-26 is unrecommended by the Nostr protocol')
class Nip26 {
  const Nip26._();

  /// Create a delegation tag.
  ///
  /// The delegator signs `nostr:delegation:<delegateePubkey>:<conditions>`
  /// and the resulting tag is added to events signed by the delegatee.
  static List<String> createDelegationTag({
    required String delegatorPrivateKey,
    required String delegateePubkey,
    required String conditions,
  }) {
    final delegatorPubkey = bip340.getPublicKey(delegatorPrivateKey);
    final token = _signDelegation(
      delegatorPrivateKey,
      delegateePubkey,
      conditions,
    );

    return ['delegation', delegatorPubkey, conditions, token];
  }

  /// Verify a delegation tag on an event.
  ///
  /// Checks that:
  /// 1. The delegation signature is valid
  /// 2. The event satisfies all conditions (kind, created_at range)
  static bool verifyDelegation(Event event) {
    final delegationTags = event.getTagsByName('delegation');
    if (delegationTags.isEmpty) return false;

    final tag = delegationTags.first;
    if (tag.length < 4) return false;

    final delegatorPubkey = tag[1];
    final conditions = tag[2];
    final token = tag[3];

    // Verify the signature
    final message = 'nostr:delegation:${event.pubkey}:$conditions';
    final messageHash = sha256.convert(utf8.encode(message)).toString();

    try {
      if (!bip340.verify(delegatorPubkey, messageHash, token)) {
        return false;
      }
    } catch (_) {
      return false;
    }

    // Parse and verify conditions
    final parsed = parseDelegationConditions(conditions);
    if (parsed.kind != null && event.kind != parsed.kind) return false;
    if (parsed.createdAfter != null &&
        event.createdAt <= parsed.createdAfter!) {
      return false;
    }
    if (parsed.createdBefore != null &&
        event.createdAt >= parsed.createdBefore!) {
      return false;
    }

    return true;
  }

  /// Parse a delegation conditions string.
  ///
  /// Format: `kind=<int>&created_at<int>&created_at>int`
  static DelegationConditions parseDelegationConditions(String conditions) {
    int? kind;
    int? createdAfter;
    int? createdBefore;

    for (final part in conditions.split('&')) {
      if (part.startsWith('kind=')) {
        kind = int.tryParse(part.substring(5));
      } else if (part.startsWith('created_at>')) {
        createdAfter = int.tryParse(part.substring(11));
      } else if (part.startsWith('created_at<')) {
        createdBefore = int.tryParse(part.substring(11));
      }
    }

    return DelegationConditions(
      kind: kind,
      createdAfter: createdAfter,
      createdBefore: createdBefore,
    );
  }

  /// Build a conditions query string.
  static String buildConditions({
    int? kind,
    int? createdAfter,
    int? createdBefore,
  }) {
    final parts = <String>[];
    if (kind != null) parts.add('kind=$kind');
    if (createdAfter != null) parts.add('created_at>$createdAfter');
    if (createdBefore != null) parts.add('created_at<$createdBefore');
    return parts.join('&');
  }

  static String _signDelegation(
    String delegatorPrivateKey,
    String delegateePubkey,
    String conditions,
  ) {
    final message = 'nostr:delegation:$delegateePubkey:$conditions';
    final messageHash = sha256.convert(utf8.encode(message)).toString();
    return bip340.sign(delegatorPrivateKey, messageHash, '');
  }
}

/// Parsed delegation conditions.
class DelegationConditions {
  final int? kind;
  final int? createdAfter;
  final int? createdBefore;

  const DelegationConditions({
    this.kind,
    this.createdAfter,
    this.createdBefore,
  });
}
