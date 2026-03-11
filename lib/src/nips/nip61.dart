import '../core/event.dart';

/// NIP-61: Nutzaps.
///
/// Ecash-based zaps using Cashu tokens. Recipients publish their
/// nutzap configuration (kind 10019), senders create nutzaps (kind 9321),
/// and recipients redeem them (kind 7376).
class Nip61 {
  const Nip61._();

  static const int nutzapConfigKind = 10019;
  static const int nutzapKind = 9321;
  static const int redemptionKind = 7376;

  /// Create a nutzap configuration event (kind 10019).
  static Event createNutzapConfig({
    required String privateKey,
    required List<String> relays,
    required List<String> mints,
    required String p2pkPubkey,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      for (final relay in relays) ['relay', relay],
      for (final mint in mints) ['mint', mint],
      ['pubkey', p2pkPubkey],
      ...additionalTags,
    ];

    return Event.sign(
      kind: nutzapConfigKind,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a nutzap event (kind 9321).
  static Event createNutzap({
    required String privateKey,
    required String recipientPubkey,
    required List<String> proofs,
    required String mint,
    required String unit,
    String? eventId,
    int? eventKind,
    String? comment,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      for (final proof in proofs) ['proof', proof],
      ['u', mint],
      ['unit', unit],
      ['p', recipientPubkey],
      if (eventId != null) ['e', eventId],
      if (eventKind != null) ['k', eventKind.toString()],
      ...additionalTags,
    ];

    return Event.sign(
      kind: nutzapKind,
      content: comment ?? '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a nutzap redemption event (kind 7376).
  static Event createNutzapRedemption({
    required String privateKey,
    required String nutzapEventId,
    required String senderPubkey,
    required String direction,
    required int amount,
    required String unit,
    String? createdTokenEventId,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['e', nutzapEventId],
      ['p', senderPubkey],
      ['direction', direction],
      ['amount', amount.toString()],
      ['unit', unit],
      if (createdTokenEventId != null) ['created', createdTokenEventId],
      ...additionalTags,
    ];

    return Event.sign(
      kind: redemptionKind,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse nutzap config from a kind 10019 event.
  static NutzapConfig parseNutzapConfig(Event event) {
    final relays = event
        .getTagsByName('relay')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();
    final mints = event
        .getTagsByName('mint')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();

    return NutzapConfig(
      relays: relays,
      mints: mints,
      p2pkPubkey: event.getFirstTagValue('pubkey') ?? '',
    );
  }

  /// Parse nutzap data from a kind 9321 event.
  static NutzapData parseNutzap(Event event) {
    final proofs = event
        .getTagsByName('proof')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();

    return NutzapData(
      proofs: proofs,
      mint: event.getFirstTagValue('u') ?? '',
      unit: event.getFirstTagValue('unit') ?? '',
      recipientPubkey: event.getFirstTagValue('p') ?? '',
      eventId: event.getFirstTagValue('e'),
      eventKind: int.tryParse(event.getFirstTagValue('k') ?? ''),
      comment: event.content.isNotEmpty ? event.content : null,
    );
  }
}

/// Nutzap configuration data.
class NutzapConfig {
  final List<String> relays;
  final List<String> mints;
  final String p2pkPubkey;

  const NutzapConfig({
    required this.relays,
    required this.mints,
    required this.p2pkPubkey,
  });
}

/// Parsed nutzap data.
class NutzapData {
  final List<String> proofs;
  final String mint;
  final String unit;
  final String recipientPubkey;
  final String? eventId;
  final int? eventKind;
  final String? comment;

  const NutzapData({
    required this.proofs,
    required this.mint,
    required this.unit,
    required this.recipientPubkey,
    this.eventId,
    this.eventKind,
    this.comment,
  });
}
