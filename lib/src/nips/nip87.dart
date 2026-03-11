import '../core/event.dart';

/// NIP-87: Ecash Mint Discoverability.
///
/// Event kinds for announcing and recommending ecash mints:
/// - 38172: Cashu mint announcement
/// - 38173: Fedimint announcement
/// - 38000: Mint recommendation
class Nip87 {
  const Nip87._();

  static const int cashuMintKind = 38172;
  static const int fedimintKind = 38173;
  static const int mintRecommendationKind = 38000;

  /// Create a Cashu mint announcement (kind 38172).
  static Event createCashuMintAnnouncement({
    required String privateKey,
    required String mintPubkey,
    required String url,
    List<int> nuts = const [],
    String? network,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', mintPubkey],
      ['u', url],
      if (nuts.isNotEmpty) ['nuts', ...nuts.map((n) => n.toString())],
      if (network != null) ['n', network],
      ...additionalTags,
    ];

    return Event.sign(
      kind: cashuMintKind,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a Fedimint announcement (kind 38173).
  static Event createFedimintAnnouncement({
    required String privateKey,
    required String federationId,
    List<String> inviteCodes = const [],
    List<String> modules = const [],
    String? network,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', federationId],
      for (final code in inviteCodes) ['invite', code],
      for (final module in modules) ['module', module],
      if (network != null) ['n', network],
      ...additionalTags,
    ];

    return Event.sign(
      kind: fedimintKind,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a mint recommendation (kind 38000).
  static Event createMintRecommendation({
    required String privateKey,
    required int mintKind,
    required String identifier,
    List<String> urls = const [],
    String? mintAddress,
    String? content,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', '$mintKind:$identifier'],
      ['k', mintKind.toString()],
      for (final url in urls) ['u', url],
      if (mintAddress != null) ['a', mintAddress],
      ...additionalTags,
    ];

    return Event.sign(
      kind: mintRecommendationKind,
      content: content ?? '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse Cashu mint data from a kind 38172 event.
  static CashuMintData parseCashuMint(Event event) {
    final nutsTags = event.getTagsByName('nuts');
    final nuts = nutsTags.isNotEmpty
        ? nutsTags.first
              .skip(1)
              .map((s) => int.tryParse(s.trim()) ?? 0)
              .toList()
        : <int>[];

    return CashuMintData(
      mintPubkey: event.getFirstTagValue('d') ?? '',
      url: event.getFirstTagValue('u') ?? '',
      nuts: nuts,
      network: event.getFirstTagValue('n'),
    );
  }

  /// Parse Fedimint data from a kind 38173 event.
  static FedimintData parseFedimint(Event event) {
    return FedimintData(
      federationId: event.getFirstTagValue('d') ?? '',
      inviteCodes: event
          .getTagsByName('invite')
          .where((t) => t.length >= 2)
          .map((t) => t[1])
          .toList(),
      modules: event
          .getTagsByName('module')
          .where((t) => t.length >= 2)
          .map((t) => t[1])
          .toList(),
      network: event.getFirstTagValue('n'),
    );
  }
}

/// Parsed Cashu mint announcement data.
class CashuMintData {
  final String mintPubkey;
  final String url;
  final List<int> nuts;
  final String? network;

  const CashuMintData({
    required this.mintPubkey,
    required this.url,
    this.nuts = const [],
    this.network,
  });
}

/// Parsed Fedimint announcement data.
class FedimintData {
  final String federationId;
  final List<String> inviteCodes;
  final List<String> modules;
  final String? network;

  const FedimintData({
    required this.federationId,
    this.inviteCodes = const [],
    this.modules = const [],
    this.network,
  });
}
