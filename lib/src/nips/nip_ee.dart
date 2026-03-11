import '../core/event.dart';

/// NIP-EE: End-to-End Encrypted Messaging using MLS Protocol.
///
/// Defines event kinds and data models for MLS-based group encryption.
/// Full MLS protocol implementation requires an external MLS library.
///
/// Event kinds:
/// - 443: KeyPackage (for others to add you to groups)
/// - 444: Welcome (invite to join a group, gift-wrapped)
/// - 445: Group message (encrypted with MLS exporter_secret)
/// - 10051: KeyPackage relay list
///
/// Note: This NIP is unrecommended and experimental.
@Deprecated('NIP-EE is unrecommended by the Nostr protocol')
class NipEE {
  const NipEE._();

  static const int keyPackageKind = 443;
  static const int welcomeKind = 444;
  static const int groupMessageKind = 445;
  static const int keyPackageRelaysKind = 10051;

  /// Create a KeyPackage event (kind 443).
  static Event createKeyPackageEvent({
    required String privateKey,
    required String keyPackageData,
    int? protocolVersion,
    int? ciphersuite,
    List<String> extensions = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      if (protocolVersion != null)
        ['mls_protocol_version', protocolVersion.toString()],
      if (ciphersuite != null) ['mls_ciphersuite', ciphersuite.toString()],
      for (final ext in extensions) ['mls_extension', ext],
      ...additionalTags,
    ];

    return Event.sign(
      kind: keyPackageKind,
      content: keyPackageData,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a KeyPackage relay list event (kind 10051).
  static Event createKeyPackageRelaysEvent({
    required String privateKey,
    required List<String> relays,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      for (final relay in relays) ['relay', relay],
      ...additionalTags,
    ];

    return Event.sign(
      kind: keyPackageRelaysKind,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse KeyPackage data from a kind 443 event.
  static KeyPackageInfo parseKeyPackage(Event event) {
    return KeyPackageInfo(
      keyPackageData: event.content,
      protocolVersion: int.tryParse(
        event.getFirstTagValue('mls_protocol_version') ?? '',
      ),
      ciphersuite: int.tryParse(
        event.getFirstTagValue('mls_ciphersuite') ?? '',
      ),
      extensions: event
          .getTagsByName('mls_extension')
          .where((t) => t.length >= 2)
          .map((t) => t[1])
          .toList(),
      pubkey: event.pubkey,
    );
  }

  /// Parse KeyPackage relay list from a kind 10051 event.
  static List<String> parseKeyPackageRelays(Event event) {
    return event
        .getTagsByName('relay')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();
  }
}

/// Parsed KeyPackage info.
class KeyPackageInfo {
  final String keyPackageData;
  final int? protocolVersion;
  final int? ciphersuite;
  final List<String> extensions;
  final String pubkey;

  const KeyPackageInfo({
    required this.keyPackageData,
    this.protocolVersion,
    this.ciphersuite,
    this.extensions = const [],
    required this.pubkey,
  });
}
