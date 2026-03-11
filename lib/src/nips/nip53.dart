import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-53: Live Activities.
///
/// Kind 30311 addressable events for live streaming activities,
/// and kind 1311 for live chat messages.
class Nip53 {
  const Nip53._();

  /// Create a live event (activity).
  static Event createLiveEvent({
    required String privateKey,
    required String identifier,
    required String title,
    required LiveStatus status,
    String? summary,
    String? image,
    String? streaming,
    String? recording,
    int? starts,
    int? ends,
    List<String> hashtags = const [],
    List<LiveParticipant> participants = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['title', title],
      ['status', status.name],
      if (summary != null) ['summary', summary],
      if (image != null) ['image', image],
      if (streaming != null) ['streaming', streaming],
      if (recording != null) ['recording', recording],
      if (starts != null) ['starts', starts.toString()],
      if (ends != null) ['ends', ends.toString()],
      for (final tag in hashtags) ['t', tag],
      for (final p in participants)
        ['p', p.pubkey, p.relayUrl ?? '', p.role ?? ''],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.liveEvent,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Send a live chat message.
  static Event createLiveChatMessage({
    required String privateKey,
    required String liveEventCoordinate,
    required String content,
    String? replyToEventId,
  }) {
    final tags = <List<String>>[
      ['a', liveEventCoordinate],
      if (replyToEventId != null) ['e', replyToEventId],
    ];

    return Event.sign(
      kind: EventKind.liveChatMessage,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse live event metadata.
  static LiveEventData parseLiveEvent(Event event) {
    final statusStr = event.getFirstTagValue('status');
    LiveStatus status;
    switch (statusStr) {
      case 'live':
        status = LiveStatus.live;
      case 'ended':
        status = LiveStatus.ended;
      default:
        status = LiveStatus.planned;
    }

    return LiveEventData(
      identifier: event.dTag ?? '',
      title: event.getFirstTagValue('title') ?? '',
      status: status,
      summary: event.getFirstTagValue('summary'),
      image: event.getFirstTagValue('image'),
      streaming: event.getFirstTagValue('streaming'),
      recording: event.getFirstTagValue('recording'),
    );
  }
}

/// Live event status.
enum LiveStatus { planned, live, ended }

/// A participant in a live event.
class LiveParticipant {
  final String pubkey;
  final String? relayUrl;
  final String? role;

  const LiveParticipant({required this.pubkey, this.relayUrl, this.role});
}

/// Parsed live event data.
class LiveEventData {
  final String identifier;
  final String title;
  final LiveStatus status;
  final String? summary;
  final String? image;
  final String? streaming;
  final String? recording;

  const LiveEventData({
    required this.identifier,
    required this.title,
    required this.status,
    this.summary,
    this.image,
    this.streaming,
    this.recording,
  });
}
