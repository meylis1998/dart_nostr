import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-54: Wiki.
///
/// Kind 30818 addressable events for wiki articles, using
/// the d-tag as the article topic/title.
class Nip54 {
  const Nip54._();

  /// Create a wiki article.
  ///
  /// [topic] is the article topic used as the d-tag (lowercase, normalized).
  /// [content] is the article body in Markdown/AsciiDoc.
  static Event createArticle({
    required String privateKey,
    required String topic,
    required String content,
    String? title,
    String? summary,
    List<String> hashtags = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final normalizedTopic = _normalizeTopic(topic);

    final tags = <List<String>>[
      ['d', normalizedTopic],
      if (title != null) ['title', title],
      if (summary != null) ['summary', summary],
      for (final tag in hashtags) ['t', tag],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.wikiArticle,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Normalize a topic string for use as a d-tag.
  static String _normalizeTopic(String topic) {
    return topic.toLowerCase().replaceAll(RegExp(r'[^a-z0-9-]'), '-');
  }

  /// Get the topic from a wiki article event.
  static String? getTopic(Event event) => event.dTag;

  /// Get the title from a wiki article event.
  static String? getTitle(Event event) =>
      event.getFirstTagValue('title') ?? event.dTag;
}
