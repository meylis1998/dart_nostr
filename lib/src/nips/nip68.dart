import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-68: Picture-first Feeds.
///
/// Kind 20 events for image-focused posts.
class Nip68 {
  const Nip68._();

  /// Create a picture post.
  static Event createPicture({
    required String privateKey,
    required String content,
    required List<String> imageUrls,
    String? alt,
    List<String> hashtags = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      for (final url in imageUrls) ['imeta', 'url $url'],
      if (alt != null) ['alt', alt],
      for (final tag in hashtags) ['t', tag],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.picture,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Get image URLs from a picture event.
  static List<String> getImageUrls(Event event) {
    final urls = <String>[];
    for (final tag in event.getTagsByName('imeta')) {
      for (var i = 1; i < tag.length; i++) {
        if (tag[i].startsWith('url ')) {
          urls.add(tag[i].substring(4));
        }
      }
    }
    return urls;
  }
}
