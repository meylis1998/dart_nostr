import 'dart:convert';

import 'package:bip340/bip340.dart' as bip340;

import '../core/event.dart';
import '../crypto/nip44.dart';

/// NIP-60: Cashu Wallet.
///
/// Defines events for managing Cashu ecash wallets on Nostr.
/// All sensitive content is encrypted with NIP-44 to self.
///
/// Event kinds:
/// - 17375: Wallet (replaceable, encrypted)
/// - 7375: Token (encrypted proofs)
/// - 7376: Spending history (encrypted)
/// - 7374: Mint quote (encrypted)
/// - 10019: Wallet info pointers (public)
class Nip60 {
  const Nip60._();

  static const int walletKind = 17375;
  static const int tokenKind = 7375;
  static const int spendingHistoryKind = 7376;
  static const int quoteKind = 7374;
  static const int walletInfoKind = 10019;

  /// Create a wallet event (kind 17375).
  /// Content is NIP-44 encrypted to self with wallet privkey and mint URLs.
  static Event createWalletEvent({
    required String privateKey,
    required String walletPrivkey,
    required List<String> mints,
    List<List<String>> additionalTags = const [],
  }) {
    final pubkey = _getPubkeyFromPrivkey(privateKey);
    final innerContent = jsonEncode({'privkey': walletPrivkey, 'mints': mints});
    final encrypted = Nip44.encrypt(privateKey, pubkey, innerContent);

    final tags = <List<String>>[
      ['d', 'wallet'],
      ...additionalTags,
    ];

    return Event.sign(
      kind: walletKind,
      content: encrypted,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a token event (kind 7375).
  /// Content is NIP-44 encrypted JSON with mint, unit, proofs, and deleted token IDs.
  static Event createTokenEvent({
    required String privateKey,
    required String mint,
    required String unit,
    required List<Map<String, dynamic>> proofs,
    List<String> destroyedTokenIds = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final pubkey = _getPubkeyFromPrivkey(privateKey);
    final innerContent = jsonEncode({
      'mint': mint,
      'unit': unit,
      'proofs': proofs,
      if (destroyedTokenIds.isNotEmpty) 'del': destroyedTokenIds,
    });
    final encrypted = Nip44.encrypt(privateKey, pubkey, innerContent);

    return Event.sign(
      kind: tokenKind,
      content: encrypted,
      tags: [...additionalTags],
      privateKey: privateKey,
    );
  }

  /// Create a spending history event (kind 7376).
  static Event createSpendingHistoryEvent({
    required String privateKey,
    required String direction,
    required int amount,
    required String unit,
    List<List<String>> relatedEvents = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final pubkey = _getPubkeyFromPrivkey(privateKey);
    final innerContent = jsonEncode({
      'direction': direction,
      'amount': amount,
      'unit': unit,
    });
    final encrypted = Nip44.encrypt(privateKey, pubkey, innerContent);

    final tags = <List<String>>[...relatedEvents, ...additionalTags];

    return Event.sign(
      kind: spendingHistoryKind,
      content: encrypted,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a mint quote event (kind 7374).
  static Event createQuoteEvent({
    required String privateKey,
    required String quoteId,
    required String mint,
    int? expiration,
    List<List<String>> additionalTags = const [],
  }) {
    final pubkey = _getPubkeyFromPrivkey(privateKey);
    final innerContent = jsonEncode({'quote_id': quoteId, 'mint': mint});
    final encrypted = Nip44.encrypt(privateKey, pubkey, innerContent);

    final tags = <List<String>>[
      if (expiration != null) ['expiration', expiration.toString()],
      ...additionalTags,
    ];

    return Event.sign(
      kind: quoteKind,
      content: encrypted,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a wallet info event (kind 10019, public metadata).
  static Event createWalletInfoEvent({
    required String privateKey,
    required List<String> relays,
    required List<MintInfo> mints,
    String? p2pkPubkey,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      for (final relay in relays) ['relay', relay],
      for (final mint in mints) ['mint', mint.url, mint.unit],
      if (p2pkPubkey != null) ['pubkey', p2pkPubkey],
      ...additionalTags,
    ];

    return Event.sign(
      kind: walletInfoKind,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse wallet info from a kind 10019 event.
  static WalletInfo parseWalletInfo(Event event) {
    final relays = event
        .getTagsByName('relay')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();

    final mints = event
        .getTagsByName('mint')
        .where((t) => t.length >= 3)
        .map((t) => MintInfo(url: t[1], unit: t[2]))
        .toList();

    return WalletInfo(
      relays: relays,
      mints: mints,
      p2pkPubkey: event.getFirstTagValue('pubkey'),
    );
  }

  /// Decrypt and parse a wallet event.
  static WalletData parseWalletEvent({
    required String privateKey,
    required Event event,
  }) {
    final decrypted = Nip44.decrypt(privateKey, event.pubkey, event.content);
    final data = jsonDecode(decrypted) as Map<String, dynamic>;
    return WalletData(
      privkey: data['privkey'] as String,
      mints: (data['mints'] as List).cast<String>(),
    );
  }

  /// Decrypt and parse a token event.
  static TokenData parseTokenEvent({
    required String privateKey,
    required Event event,
  }) {
    final decrypted = Nip44.decrypt(privateKey, event.pubkey, event.content);
    final data = jsonDecode(decrypted) as Map<String, dynamic>;
    return TokenData(
      mint: data['mint'] as String,
      unit: data['unit'] as String,
      proofs: (data['proofs'] as List).cast<Map<String, dynamic>>(),
      destroyedTokenIds: data.containsKey('del')
          ? (data['del'] as List).cast<String>()
          : [],
    );
  }

  static String _getPubkeyFromPrivkey(String privateKey) {
    return bip340.getPublicKey(privateKey);
  }
}

/// Mint info for wallet info events.
class MintInfo {
  final String url;
  final String unit;

  const MintInfo({required this.url, required this.unit});
}

/// Parsed wallet data (decrypted).
class WalletData {
  final String privkey;
  final List<String> mints;

  const WalletData({required this.privkey, required this.mints});
}

/// Parsed token data (decrypted).
class TokenData {
  final String mint;
  final String unit;
  final List<Map<String, dynamic>> proofs;
  final List<String> destroyedTokenIds;

  const TokenData({
    required this.mint,
    required this.unit,
    required this.proofs,
    this.destroyedTokenIds = const [],
  });
}

/// Parsed wallet info (public).
class WalletInfo {
  final List<String> relays;
  final List<MintInfo> mints;
  final String? p2pkPubkey;

  const WalletInfo({
    required this.relays,
    required this.mints,
    this.p2pkPubkey,
  });
}
