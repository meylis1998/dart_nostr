import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-84: Highlights.
///
/// Kind 9802 events for highlighting/quoting text from long-form content,
/// articles, or web pages.
class Nip84 {
  const Nip84._();

  /// Create a highlight of a Nostr event (article, note).
  static Event createHighlight({
    required String privateKey,
    required String highlightedText,
    String? sourceEventId,
    String? sourceCoordinate,
    String? sourcePubkey,
    String? sourceUrl,
    String? comment,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      if (sourceEventId != null) ['e', sourceEventId],
      if (sourceCoordinate != null) ['a', sourceCoordinate],
      if (sourcePubkey != null) ['p', sourcePubkey],
      if (sourceUrl != null) ['r', sourceUrl],
      if (comment != null) ['comment', comment],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.highlight,
      content: highlightedText,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Get the source URL from a highlight.
  static String? getSourceUrl(Event event) => event.getFirstTagValue('r');

  /// Get the comment on a highlight.
  static String? getComment(Event event) => event.getFirstTagValue('comment');
}
