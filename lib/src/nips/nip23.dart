import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-23: Long-form Content.
///
/// Kind 30023 addressable events for blog posts, articles, and other
/// long-form written content. Content is Markdown.
class Nip23 {
  const Nip23._();

  /// Create a long-form content event.
  static Event createArticle({
    required String privateKey,
    required String content,
    required String identifier,
    String? title,
    String? summary,
    String? image,
    DateTime? publishedAt,
    List<String> hashtags = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      if (title != null) ['title', title],
      if (summary != null) ['summary', summary],
      if (image != null) ['image', image],
      if (publishedAt != null)
        [
          'published_at',
          (publishedAt.millisecondsSinceEpoch ~/ 1000).toString(),
        ],
      for (final tag in hashtags) ['t', tag],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.longFormContent,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a draft long-form content event.
  static Event createDraft({
    required String privateKey,
    required String content,
    required String identifier,
    String? title,
    String? summary,
    String? image,
    List<String> hashtags = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      if (title != null) ['title', title],
      if (summary != null) ['summary', summary],
      if (image != null) ['image', image],
      for (final tag in hashtags) ['t', tag],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.draftLongFormContent,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse article metadata from a long-form content event.
  static ArticleMetadata parseArticle(Event event) {
    return ArticleMetadata(
      identifier: event.dTag ?? '',
      title: event.getFirstTagValue('title'),
      summary: event.getFirstTagValue('summary'),
      image: event.getFirstTagValue('image'),
      publishedAt: _parseTimestamp(event.getFirstTagValue('published_at')),
      hashtags: event
          .getTagsByName('t')
          .where((t) => t.length >= 2)
          .map((t) => t[1])
          .toList(),
      content: event.content,
    );
  }

  static DateTime? _parseTimestamp(String? value) {
    if (value == null) return null;
    final seconds = int.tryParse(value);
    if (seconds == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  }
}

/// Parsed article metadata from a NIP-23 event.
class ArticleMetadata {
  final String identifier;
  final String? title;
  final String? summary;
  final String? image;
  final DateTime? publishedAt;
  final List<String> hashtags;
  final String content;

  const ArticleMetadata({
    required this.identifier,
    this.title,
    this.summary,
    this.image,
    this.publishedAt,
    this.hashtags = const [],
    required this.content,
  });
}
