import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-71: Video Events.
///
/// Kind 34235 for horizontal/landscape video events,
/// kind 34236 for short-form portrait (vertical) video events.
class Nip71 {
  const Nip71._();

  /// Create a video event.
  static Event createVideoEvent({
    required String privateKey,
    required String identifier,
    required String title,
    required String url,
    String? summary,
    String? image,
    String? thumb,
    int? duration,
    String? contentWarning,
    List<String> hashtags = const [],
    bool isShortForm = false,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['title', title],
      ['url', url],
      if (summary != null) ['summary', summary],
      if (image != null) ['image', image],
      if (thumb != null) ['thumb', thumb],
      if (duration != null) ['duration', duration.toString()],
      if (contentWarning != null) ['content-warning', contentWarning],
      for (final tag in hashtags) ['t', tag],
      ...additionalTags,
    ];

    return Event.sign(
      kind: isShortForm ? EventKind.shortVideo : EventKind.videoEvent,
      content: summary ?? '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse video event metadata.
  static VideoData parseVideo(Event event) {
    return VideoData(
      identifier: event.dTag ?? '',
      title: event.getFirstTagValue('title') ?? '',
      url: event.getFirstTagValue('url') ?? '',
      summary: event.getFirstTagValue('summary'),
      image: event.getFirstTagValue('image'),
      thumb: event.getFirstTagValue('thumb'),
      duration: int.tryParse(event.getFirstTagValue('duration') ?? ''),
    );
  }
}

/// Parsed video data.
class VideoData {
  final String identifier;
  final String title;
  final String url;
  final String? summary;
  final String? image;
  final String? thumb;
  final int? duration;

  const VideoData({
    required this.identifier,
    required this.title,
    required this.url,
    this.summary,
    this.image,
    this.thumb,
    this.duration,
  });
}
