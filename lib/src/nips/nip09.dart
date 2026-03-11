import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-09: Event Deletion Request.
///
/// Kind 5 events request deletion of previously published events.
class Nip09 {
  const Nip09._();

  /// Create an event deletion request.
  ///
  /// [eventIds] are the IDs of events to delete.
  /// [reason] is an optional human-readable reason.
  /// [addressableCoordinates] are optional addressable event coordinates
  /// (format: `<kind>:<pubkey>:<d-tag>`) to delete.
  static Event createDeletionRequest({
    required String privateKey,
    List<String> eventIds = const [],
    List<String> addressableCoordinates = const [],
    String reason = '',
  }) {
    final tags = <List<String>>[
      for (final id in eventIds) ['e', id],
      for (final coord in addressableCoordinates) ['a', coord],
    ];

    return Event.sign(
      kind: EventKind.eventDeletion,
      content: reason,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse deleted event IDs from a deletion request.
  static List<String> getDeletedEventIds(Event event) {
    if (event.kind != EventKind.eventDeletion) {
      throw ArgumentError('Expected kind ${EventKind.eventDeletion}');
    }
    return event
        .getTagsByName('e')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();
  }

  /// Parse deleted addressable coordinates from a deletion request.
  static List<String> getDeletedCoordinates(Event event) {
    if (event.kind != EventKind.eventDeletion) {
      throw ArgumentError('Expected kind ${EventKind.eventDeletion}');
    }
    return event
        .getTagsByName('a')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();
  }

  /// Get the deletion reason.
  static String getReason(Event event) => event.content;
}
