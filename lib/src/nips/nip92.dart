import '../core/event.dart';

/// NIP-92: Media Attachments.
///
/// Adds `imeta` tags to events for inline media metadata,
/// providing structured information about media URLs in content.
class Nip92 {
  const Nip92._();

  /// Create an imeta tag for a media attachment.
  static List<String> createImetaTag(MediaAttachment attachment) {
    final parts = <String>['imeta'];
    parts.add('url ${attachment.url}');
    if (attachment.mimeType != null) parts.add('m ${attachment.mimeType}');
    if (attachment.alt != null) parts.add('alt ${attachment.alt}');
    if (attachment.hash != null) parts.add('x ${attachment.hash}');
    if (attachment.size != null) parts.add('size ${attachment.size}');
    if (attachment.dimensions != null)
      parts.add('dim ${attachment.dimensions}');
    if (attachment.blurhash != null)
      parts.add('blurhash ${attachment.blurhash}');
    if (attachment.thumb != null) parts.add('thumb ${attachment.thumb}');
    if (attachment.fallbackUrl != null)
      parts.add('fallback ${attachment.fallbackUrl}');
    return parts;
  }

  /// Parse media attachments from an event's imeta tags.
  static List<MediaAttachment> parseAttachments(Event event) {
    return event.getTagsByName('imeta').map((tag) {
      String? url, mimeType, alt, hash, dimensions, blurhash, thumb, fallback;
      int? size;

      for (var i = 1; i < tag.length; i++) {
        final part = tag[i];
        if (part.startsWith('url '))
          url = part.substring(4);
        else if (part.startsWith('m '))
          mimeType = part.substring(2);
        else if (part.startsWith('alt '))
          alt = part.substring(4);
        else if (part.startsWith('x '))
          hash = part.substring(2);
        else if (part.startsWith('size '))
          size = int.tryParse(part.substring(5));
        else if (part.startsWith('dim '))
          dimensions = part.substring(4);
        else if (part.startsWith('blurhash '))
          blurhash = part.substring(9);
        else if (part.startsWith('thumb '))
          thumb = part.substring(6);
        else if (part.startsWith('fallback '))
          fallback = part.substring(9);
      }

      return MediaAttachment(
        url: url ?? '',
        mimeType: mimeType,
        alt: alt,
        hash: hash,
        size: size,
        dimensions: dimensions,
        blurhash: blurhash,
        thumb: thumb,
        fallbackUrl: fallback,
      );
    }).toList();
  }
}

/// A media attachment with metadata.
class MediaAttachment {
  final String url;
  final String? mimeType;
  final String? alt;
  final String? hash;
  final int? size;
  final String? dimensions;
  final String? blurhash;
  final String? thumb;
  final String? fallbackUrl;

  const MediaAttachment({
    required this.url,
    this.mimeType,
    this.alt,
    this.hash,
    this.size,
    this.dimensions,
    this.blurhash,
    this.thumb,
    this.fallbackUrl,
  });
}
