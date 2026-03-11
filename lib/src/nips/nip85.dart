import '../core/event.dart';

/// NIP-85: Trusted Assertions.
///
/// Services publish assertions about users, events, addresses, or external IDs.
/// Users declare their trusted assertion providers via kind 10040.
///
/// Assertion kinds:
/// - 30382: User assertions (d-tag = subject pubkey)
/// - 30383: Event assertions (d-tag = subject event ID)
/// - 30384: Addressable event assertions (d-tag = subject `kind:pubkey:d-tag`)
/// - 30385: External ID assertions (d-tag = subject external ID)
class Nip85 {
  const Nip85._();

  static const int userAssertionKind = 30382;
  static const int eventAssertionKind = 30383;
  static const int addressableAssertionKind = 30384;
  static const int externalIdAssertionKind = 30385;
  static const int providerDeclarationKind = 10040;

  /// Create a user assertion (kind 30382).
  static Event createUserAssertion({
    required String servicePrivateKey,
    required String subjectPubkey,
    Map<String, String> metrics = const {},
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', subjectPubkey],
      for (final entry in metrics.entries) [entry.key, entry.value],
      ...additionalTags,
    ];

    return Event.sign(
      kind: userAssertionKind,
      content: '',
      tags: tags,
      privateKey: servicePrivateKey,
    );
  }

  /// Create an event assertion (kind 30383).
  static Event createEventAssertion({
    required String servicePrivateKey,
    required String subjectEventId,
    Map<String, String> metrics = const {},
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', subjectEventId],
      for (final entry in metrics.entries) [entry.key, entry.value],
      ...additionalTags,
    ];

    return Event.sign(
      kind: eventAssertionKind,
      content: '',
      tags: tags,
      privateKey: servicePrivateKey,
    );
  }

  /// Create an addressable event assertion (kind 30384).
  static Event createAddressableAssertion({
    required String servicePrivateKey,
    required String subjectAddress,
    Map<String, String> metrics = const {},
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', subjectAddress],
      for (final entry in metrics.entries) [entry.key, entry.value],
      ...additionalTags,
    ];

    return Event.sign(
      kind: addressableAssertionKind,
      content: '',
      tags: tags,
      privateKey: servicePrivateKey,
    );
  }

  /// Create an external ID assertion (kind 30385).
  static Event createExternalIdAssertion({
    required String servicePrivateKey,
    required String subjectExternalId,
    Map<String, String> metrics = const {},
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', subjectExternalId],
      for (final entry in metrics.entries) [entry.key, entry.value],
      ...additionalTags,
    ];

    return Event.sign(
      kind: externalIdAssertionKind,
      content: '',
      tags: tags,
      privateKey: servicePrivateKey,
    );
  }

  /// Create a provider declaration (kind 10040).
  static Event createProviderDeclaration({
    required String userPrivateKey,
    required List<AssertionProvider> providers,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      for (final provider in providers)
        [provider.kindTag, provider.servicePubkey, provider.relayHint ?? ''],
      ...additionalTags,
    ];

    return Event.sign(
      kind: providerDeclarationKind,
      content: '',
      tags: tags,
      privateKey: userPrivateKey,
    );
  }

  /// Parse assertion metrics from an assertion event.
  static Map<String, String> parseAssertionMetrics(Event event) {
    final metrics = <String, String>{};
    for (final tag in event.tags) {
      if (tag.length >= 2 && tag[0] != 'd') {
        metrics[tag[0]] = tag[1];
      }
    }
    return metrics;
  }

  /// Parse provider declaration from a kind 10040 event.
  static List<AssertionProvider> parseProviderDeclaration(Event event) {
    return event.tags
        .where((t) => t.length >= 2 && t[0].contains(':'))
        .map(
          (t) => AssertionProvider(
            kindTag: t[0],
            servicePubkey: t[1],
            relayHint: t.length > 2 && t[2].isNotEmpty ? t[2] : null,
          ),
        )
        .toList();
  }
}

/// An assertion provider entry.
class AssertionProvider {
  /// Tag name in format `<kind>:<tag>` (e.g., `30382:followers`).
  final String kindTag;
  final String servicePubkey;
  final String? relayHint;

  const AssertionProvider({
    required this.kindTag,
    required this.servicePubkey,
    this.relayHint,
  });
}
