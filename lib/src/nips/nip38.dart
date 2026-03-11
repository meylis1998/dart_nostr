import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-38: User Statuses.
///
/// Kind 30315 addressable events for user status updates (e.g., "listening to",
/// "playing", general status).
class Nip38 {
  const Nip38._();

  /// Create a general status update.
  static Event createStatus({
    required String privateKey,
    required String statusType,
    required String content,
    String? url,
    int? expiration,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', statusType],
      if (url != null) ['r', url],
      if (expiration != null) ['expiration', expiration.toString()],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.userStatus,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a "general" status (what the user is up to).
  static Event createGeneralStatus({
    required String privateKey,
    required String content,
    int? expiration,
  }) {
    return createStatus(
      privateKey: privateKey,
      statusType: 'general',
      content: content,
      expiration: expiration,
    );
  }

  /// Create a "music" status (what the user is listening to).
  static Event createMusicStatus({
    required String privateKey,
    required String content,
    String? url,
    int? expiration,
  }) {
    return createStatus(
      privateKey: privateKey,
      statusType: 'music',
      content: content,
      url: url,
      expiration: expiration,
    );
  }

  /// Clear a status by publishing an empty one.
  static Event clearStatus({
    required String privateKey,
    required String statusType,
  }) {
    return createStatus(
      privateKey: privateKey,
      statusType: statusType,
      content: '',
    );
  }

  /// Parse status type from a status event.
  static String? getStatusType(Event event) => event.dTag;

  /// Parse the URL from a status event.
  static String? getStatusUrl(Event event) => event.getFirstTagValue('r');
}
