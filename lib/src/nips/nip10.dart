import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-10: Text Notes and Threads.
///
/// Defines conventions for threading text notes using `e` and `p` tags
/// with positional and marker-based referencing.
class Nip10 {
  const Nip10._();

  /// Create a root text note (not a reply).
  static Event createTextNote({
    required String privateKey,
    required String content,
    List<List<String>> additionalTags = const [],
  }) {
    return Event.sign(
      kind: EventKind.textNote,
      content: content,
      tags: additionalTags,
      privateKey: privateKey,
    );
  }

  /// Create a reply to an event.
  ///
  /// Uses NIP-10 marker-based threading:
  /// - `["e", rootId, relay, "root"]` — the thread root
  /// - `["e", replyToId, relay, "reply"]` — the event being replied to
  /// - `["p", pubkey]` — for each participant being notified
  static Event createReply({
    required String privateKey,
    required String content,
    required String replyToEventId,
    required String replyToAuthorPubkey,
    String? rootEventId,
    String? rootAuthorPubkey,
    String? relayUrl,
    List<String> mentionedPubkeys = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[];

    // Root tag
    final effectiveRoot = rootEventId ?? replyToEventId;
    tags.add(['e', effectiveRoot, relayUrl ?? '', 'root']);

    // Reply tag (only if different from root)
    if (rootEventId != null && rootEventId != replyToEventId) {
      tags.add(['e', replyToEventId, relayUrl ?? '', 'reply']);
    }

    // Author p tags
    if (rootAuthorPubkey != null && rootAuthorPubkey != replyToAuthorPubkey) {
      tags.add(['p', rootAuthorPubkey]);
    }
    tags.add(['p', replyToAuthorPubkey]);

    // Mentioned pubkeys
    for (final pubkey in mentionedPubkeys) {
      if (pubkey != replyToAuthorPubkey && pubkey != rootAuthorPubkey) {
        tags.add(['p', pubkey]);
      }
    }

    tags.addAll(additionalTags);

    return Event.sign(
      kind: EventKind.textNote,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse thread references from a text note event.
  static ThreadReferences parseThreadReferences(Event event) {
    String? rootEventId;
    String? replyToEventId;
    final mentionedEventIds = <String>[];
    final mentionedPubkeys = <String>[];

    // First try marker-based (preferred)
    for (final tag in event.tags) {
      if (tag.length >= 2 && tag[0] == 'e') {
        if (tag.length >= 4) {
          switch (tag[3]) {
            case 'root':
              rootEventId = tag[1];
            case 'reply':
              replyToEventId = tag[1];
            case 'mention':
              mentionedEventIds.add(tag[1]);
          }
        }
      } else if (tag.length >= 2 && tag[0] == 'p') {
        mentionedPubkeys.add(tag[1]);
      }
    }

    // Fallback to positional if no markers found
    if (rootEventId == null && replyToEventId == null) {
      final eTags = event.tags
          .where((t) => t.isNotEmpty && t[0] == 'e' && t.length >= 2)
          .toList();

      if (eTags.length == 1) {
        rootEventId = eTags[0][1];
        replyToEventId = eTags[0][1];
      } else if (eTags.length >= 2) {
        rootEventId = eTags.first[1];
        replyToEventId = eTags.last[1];
        for (var i = 1; i < eTags.length - 1; i++) {
          mentionedEventIds.add(eTags[i][1]);
        }
      }
    }

    // If no explicit reply, reply is same as root
    replyToEventId ??= rootEventId;

    return ThreadReferences(
      rootEventId: rootEventId,
      replyToEventId: replyToEventId,
      mentionedEventIds: mentionedEventIds,
      mentionedPubkeys: mentionedPubkeys,
    );
  }

  /// Check if an event is a reply.
  static bool isReply(Event event) {
    return event.tags.any((t) => t.isNotEmpty && t[0] == 'e');
  }

  /// Check if an event is a root note (not a reply).
  static bool isRoot(Event event) => !isReply(event);
}

/// Thread references extracted from an event.
class ThreadReferences {
  final String? rootEventId;
  final String? replyToEventId;
  final List<String> mentionedEventIds;
  final List<String> mentionedPubkeys;

  const ThreadReferences({
    this.rootEventId,
    this.replyToEventId,
    this.mentionedEventIds = const [],
    this.mentionedPubkeys = const [],
  });

  bool get isReply => rootEventId != null;
  bool get isRoot => !isReply;
}
