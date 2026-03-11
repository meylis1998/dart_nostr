import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-18: Reposts.
///
/// Kind 6 for reposting kind 1 text notes, kind 16 for generic reposts
/// of any other event kind.
class Nip18 {
  const Nip18._();

  /// Create a repost of a kind 1 text note.
  static Event createRepost({
    required String privateKey,
    required Event originalEvent,
    String? relayUrl,
  }) {
    final tags = <List<String>>[
      ['e', originalEvent.id, relayUrl ?? ''],
      ['p', originalEvent.pubkey],
    ];

    return Event.sign(
      kind: EventKind.repost,
      content: originalEvent.toJsonString(),
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a generic repost of any event kind.
  static Event createGenericRepost({
    required String privateKey,
    required Event originalEvent,
    String? relayUrl,
  }) {
    final tags = <List<String>>[
      ['e', originalEvent.id, relayUrl ?? ''],
      ['p', originalEvent.pubkey],
      ['k', originalEvent.kind.toString()],
    ];

    return Event.sign(
      kind: EventKind.genericRepost,
      content: originalEvent.toJsonString(),
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse the reposted event from a repost event.
  static Event? parseRepostedEvent(Event repostEvent) {
    if (repostEvent.kind != EventKind.repost &&
        repostEvent.kind != EventKind.genericRepost) {
      return null;
    }
    if (repostEvent.content.isEmpty) return null;
    try {
      return Event.fromJsonString(repostEvent.content);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// Get the original event ID from a repost.
  static String? getRepostedEventId(Event repostEvent) {
    return repostEvent.getFirstTagValue('e');
  }

  /// Get the original event author from a repost.
  static String? getRepostedAuthor(Event repostEvent) {
    return repostEvent.getFirstTagValue('p');
  }
}
