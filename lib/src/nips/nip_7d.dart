import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-7D: Threads.
///
/// Kind 11 for thread root posts with a title, using NIP-22 comments
/// (kind 1111) for replies.
class Nip7D {
  const Nip7D._();

  /// Thread root event kind.
  static const int threadKind = 11;

  /// Create a thread root event (kind 11).
  static Event createThread({
    required String privateKey,
    required String title,
    required String content,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['title', title],
      ['alt', 'Thread: $title'],
      ...additionalTags,
    ];

    return Event.sign(
      kind: threadKind,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a reply to a thread using NIP-22 comment (kind 1111).
  static Event createThreadReply({
    required String privateKey,
    required String threadEventId,
    required String threadPubkey,
    required String content,
    String? relayUrl,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['E', threadEventId, relayUrl ?? '', threadPubkey],
      ['K', threadKind.toString()],
      ['p', threadPubkey],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.comment,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse the title from a thread event.
  static String? parseThreadTitle(Event event) =>
      event.getFirstTagValue('title');

  /// Check if an event is a thread root.
  static bool isThread(Event event) => event.kind == threadKind;
}
