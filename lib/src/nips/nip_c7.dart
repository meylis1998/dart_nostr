import '../core/event.dart';

/// NIP-C7: Chats.
///
/// Kind 9 for chat messages in global/public chat contexts.
/// Replies use a `q` tag (not `e`) to reference the parent message.
/// Distinct from NIP-29 group chat which uses kind 9 with `h` group tags.
class NipC7 {
  const NipC7._();

  /// Chat message kind.
  static const int chatMessageKind = 9;

  /// Create a chat message (kind 9).
  static Event createChatMessage({
    required String privateKey,
    required String content,
    List<List<String>> additionalTags = const [],
  }) {
    return Event.sign(
      kind: chatMessageKind,
      content: content,
      tags: [...additionalTags],
      privateKey: privateKey,
    );
  }

  /// Create a chat reply (kind 9 with `q` tag).
  static Event createChatReply({
    required String privateKey,
    required String content,
    required String parentEventId,
    String? parentRelay,
    String? parentPubkey,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      [
        'q',
        parentEventId,
        parentRelay ?? '',
        if (parentPubkey != null) parentPubkey,
      ],
      if (parentPubkey != null) ['p', parentPubkey],
      ...additionalTags,
    ];

    return Event.sign(
      kind: chatMessageKind,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse the reply target from a chat message.
  static ChatReplyTarget? parseReplyTarget(Event event) {
    final qTags = event.getTagsByName('q');
    if (qTags.isEmpty) return null;

    final tag = qTags.first;
    if (tag.length < 2) return null;

    return ChatReplyTarget(
      eventId: tag[1],
      relayUrl: tag.length > 2 ? tag[2] : null,
      pubkey: tag.length > 3 ? tag[3] : null,
    );
  }

  /// Check if a chat message is a reply.
  static bool isReply(Event event) => event.getTagsByName('q').isNotEmpty;

  /// Check if an event is a chat message (without NIP-29 group context).
  static bool isChatMessage(Event event) =>
      event.kind == chatMessageKind && event.getTagsByName('h').isEmpty;
}

/// Chat reply target data.
class ChatReplyTarget {
  final String eventId;
  final String? relayUrl;
  final String? pubkey;

  const ChatReplyTarget({required this.eventId, this.relayUrl, this.pubkey});
}
