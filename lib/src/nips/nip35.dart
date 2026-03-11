import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-35: Torrents.
///
/// Kind 2003 events for sharing torrent information,
/// and kind 2004 for torrent comments.
class Nip35 {
  const Nip35._();

  /// Create a torrent event.
  static Event createTorrent({
    required String privateKey,
    required String title,
    required String btih,
    List<String> trackers = const [],
    List<TorrentFile> files = const [],
    String? description,
    List<String> hashtags = const [],
  }) {
    final tags = <List<String>>[
      ['title', title],
      ['btih', btih],
      for (final tracker in trackers) ['tracker', tracker],
      for (final file in files) ['file', file.name, file.size.toString()],
      for (final tag in hashtags) ['t', tag],
    ];

    return Event.sign(
      kind: EventKind.torrent,
      content: description ?? '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a torrent comment.
  static Event createTorrentComment({
    required String privateKey,
    required String torrentEventId,
    required String content,
    String? replyToEventId,
  }) {
    final tags = <List<String>>[
      ['e', torrentEventId, '', 'root'],
      if (replyToEventId != null) ['e', replyToEventId, '', 'reply'],
    ];

    return Event.sign(
      kind: EventKind.torrentComment,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse torrent data from an event.
  static TorrentData? parseTorrent(Event event) {
    if (event.kind != EventKind.torrent) return null;
    return TorrentData(
      title: event.getFirstTagValue('title') ?? '',
      btih: event.getFirstTagValue('btih') ?? '',
      trackers: event
          .getTagsByName('tracker')
          .where((t) => t.length >= 2)
          .map((t) => t[1])
          .toList(),
      description: event.content,
    );
  }
}

/// A file in a torrent.
class TorrentFile {
  final String name;
  final int size;

  const TorrentFile({required this.name, required this.size});
}

/// Parsed torrent data.
class TorrentData {
  final String title;
  final String btih;
  final List<String> trackers;
  final String description;

  const TorrentData({
    required this.title,
    required this.btih,
    this.trackers = const [],
    required this.description,
  });
}
