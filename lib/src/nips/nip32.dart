import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-32: Labeling.
///
/// Kind 1985 events for labeling/tagging other events, profiles, or
/// content with structured metadata.
class Nip32 {
  const Nip32._();

  /// Create a label event for a Nostr event.
  static Event createEventLabel({
    required String privateKey,
    required String eventId,
    required String eventPubkey,
    required String labelNamespace,
    required List<String> labels,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['e', eventId],
      ['p', eventPubkey],
      ['L', labelNamespace],
      for (final label in labels) ['l', label, labelNamespace],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.label,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a label event for a pubkey/profile.
  static Event createProfileLabel({
    required String privateKey,
    required String targetPubkey,
    required String labelNamespace,
    required List<String> labels,
  }) {
    final tags = <List<String>>[
      ['p', targetPubkey],
      ['L', labelNamespace],
      for (final label in labels) ['l', label, labelNamespace],
    ];

    return Event.sign(
      kind: EventKind.label,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a label for a URL or external resource.
  static Event createResourceLabel({
    required String privateKey,
    required String resourceUrl,
    required String labelNamespace,
    required List<String> labels,
  }) {
    final tags = <List<String>>[
      ['r', resourceUrl],
      ['L', labelNamespace],
      for (final label in labels) ['l', label, labelNamespace],
    ];

    return Event.sign(
      kind: EventKind.label,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse labels from a label event.
  static LabelData parseLabels(Event event) {
    final namespaces = event
        .getTagsByName('L')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();
    final labels = <LabelEntry>[];

    for (final tag in event.getTagsByName('l')) {
      if (tag.length < 2) continue;
      labels.add(
        LabelEntry(label: tag[1], namespace: tag.length > 2 ? tag[2] : null),
      );
    }

    return LabelData(namespaces: namespaces, labels: labels);
  }
}

/// Parsed label data.
class LabelData {
  final List<String> namespaces;
  final List<LabelEntry> labels;

  const LabelData({required this.namespaces, required this.labels});
}

/// A single label entry.
class LabelEntry {
  final String label;
  final String? namespace;

  const LabelEntry({required this.label, this.namespace});
}
