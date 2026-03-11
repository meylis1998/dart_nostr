import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-22: Comment.
///
/// Kind 1111 events for commenting on any content, both Nostr events
/// and external resources.
class Nip22 {
  const Nip22._();

  /// Create a comment on a Nostr event.
  static Event createComment({
    required String privateKey,
    required String content,
    required String rootEventId,
    required String rootEventPubkey,
    required int rootEventKind,
    String? parentEventId,
    String? parentEventPubkey,
    String? relayUrl,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      // Root scope
      ['E', rootEventId, relayUrl ?? '', rootEventPubkey],
      ['K', rootEventKind.toString()],
      ['P', rootEventPubkey],
      // Parent
      if (parentEventId != null) ...[
        ['e', parentEventId, relayUrl ?? ''],
      ] else ...[
        ['e', rootEventId, relayUrl ?? ''],
      ],
      ['p', parentEventPubkey ?? rootEventPubkey],
      [
        'k',
        parentEventId != null
            ? EventKind.comment.toString()
            : rootEventKind.toString(),
      ],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.comment,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a comment on an external resource (URL, etc).
  static Event createExternalComment({
    required String privateKey,
    required String content,
    required String rootUri,
    required String rootKind,
    String? parentEventId,
    String? parentEventPubkey,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['I', rootUri],
      ['K', rootKind],
      if (parentEventId != null) ...[
        ['e', parentEventId],
        if (parentEventPubkey != null) ['p', parentEventPubkey],
      ],
      ['k', parentEventId != null ? EventKind.comment.toString() : rootKind],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.comment,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse the root reference from a comment.
  static CommentRoot? parseRoot(Event event) {
    // Check for Nostr event root
    final eRoot = event.getTagsByName('E');
    if (eRoot.isNotEmpty && eRoot[0].length >= 2) {
      return NostrEventRoot(
        eventId: eRoot[0][1],
        relayUrl: eRoot[0].length > 2 ? eRoot[0][2] : null,
        pubkey: eRoot[0].length > 3 ? eRoot[0][3] : null,
      );
    }

    // Check for external root
    final iRoot = event.getTagsByName('I');
    if (iRoot.isNotEmpty && iRoot[0].length >= 2) {
      return ExternalRoot(uri: iRoot[0][1]);
    }

    return null;
  }
}

/// Root reference of a comment.
sealed class CommentRoot {}

/// A root reference to a Nostr event.
class NostrEventRoot extends CommentRoot {
  final String eventId;
  final String? relayUrl;
  final String? pubkey;

  NostrEventRoot({required this.eventId, this.relayUrl, this.pubkey});
}

/// A root reference to an external resource.
class ExternalRoot extends CommentRoot {
  final String uri;

  ExternalRoot({required this.uri});
}
