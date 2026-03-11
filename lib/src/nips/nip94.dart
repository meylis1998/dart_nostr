import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-94: File Metadata.
///
/// Kind 1063 events for publishing metadata about files
/// (images, documents, etc.) stored elsewhere.
class Nip94 {
  const Nip94._();

  /// Create a file metadata event.
  static Event createFileMetadata({
    required String privateKey,
    required String url,
    required String mimeType,
    String? description,
    String? hash,
    int? size,
    String? dimensions,
    String? blurhash,
    String? magnetUri,
    String? torrentInfoHash,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['url', url],
      ['m', mimeType],
      if (hash != null) ['x', hash],
      if (size != null) ['size', size.toString()],
      if (dimensions != null) ['dim', dimensions],
      if (blurhash != null) ['blurhash', blurhash],
      if (magnetUri != null) ['magnet', magnetUri],
      if (torrentInfoHash != null) ['i', torrentInfoHash],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.fileMetadata,
      content: description ?? '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse file metadata from an event.
  static FileMetadata? parseFileMetadata(Event event) {
    if (event.kind != EventKind.fileMetadata) return null;

    return FileMetadata(
      url: event.getFirstTagValue('url') ?? '',
      mimeType: event.getFirstTagValue('m') ?? '',
      hash: event.getFirstTagValue('x'),
      size: int.tryParse(event.getFirstTagValue('size') ?? ''),
      dimensions: event.getFirstTagValue('dim'),
      blurhash: event.getFirstTagValue('blurhash'),
      description: event.content,
    );
  }
}

/// Parsed file metadata.
class FileMetadata {
  final String url;
  final String mimeType;
  final String? hash;
  final int? size;
  final String? dimensions;
  final String? blurhash;
  final String description;

  const FileMetadata({
    required this.url,
    required this.mimeType,
    this.hash,
    this.size,
    this.dimensions,
    this.blurhash,
    required this.description,
  });
}
