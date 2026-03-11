import '../core/event.dart';

/// NIP-B0: Web Bookmarks.
///
/// Kind 39701 (addressable) for saving web bookmarks. The d-tag is the
/// URL without scheme, content is the description.
class NipB0 {
  const NipB0._();

  /// Web bookmark event kind.
  static const int bookmarkKind = 39701;

  /// Create a web bookmark event (kind 39701).
  static Event createBookmark({
    required String privateKey,
    required String url,
    String? title,
    String description = '',
    int? publishedAt,
    List<String> hashtags = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final urlWithoutScheme = _stripScheme(url);

    final tags = <List<String>>[
      ['d', urlWithoutScheme],
      if (publishedAt != null) ['published_at', publishedAt.toString()],
      if (title != null) ['title', title],
      for (final tag in hashtags) ['t', tag],
      ['alt', 'Bookmark: ${title ?? url}'],
      ...additionalTags,
    ];

    return Event.sign(
      kind: bookmarkKind,
      content: description,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse bookmark data from a kind 39701 event.
  static WebBookmark parseBookmark(Event event) {
    return WebBookmark(
      url: getBookmarkUrl(event),
      title: event.getFirstTagValue('title'),
      description: event.content,
      publishedAt: int.tryParse(event.getFirstTagValue('published_at') ?? ''),
      hashtags: event
          .getTagsByName('t')
          .map((t) => t.length > 1 ? t[1] : '')
          .where((s) => s.isNotEmpty)
          .toList(),
    );
  }

  /// Reconstruct the full URL from a bookmark event's d-tag.
  static String getBookmarkUrl(Event event) {
    final dTag = event.dTag ?? '';
    if (dTag.startsWith('http://') || dTag.startsWith('https://')) {
      return dTag;
    }
    return 'https://$dTag';
  }

  static String _stripScheme(String url) {
    if (url.startsWith('https://')) return url.substring(8);
    if (url.startsWith('http://')) return url.substring(7);
    return url;
  }
}

/// Parsed web bookmark data.
class WebBookmark {
  final String url;
  final String? title;
  final String description;
  final int? publishedAt;
  final List<String> hashtags;

  const WebBookmark({
    required this.url,
    this.title,
    this.description = '',
    this.publishedAt,
    this.hashtags = const [],
  });
}
