import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-03: OpenTimestamps Attestations for Events.
///
/// Kind 1040 events containing an OpenTimestamps proof for an existing event,
/// providing a third-party timestamp attestation.
class Nip03 {
  const Nip03._();

  /// Create an OpenTimestamps attestation event.
  ///
  /// [ots] is the base64-encoded OpenTimestamps proof.
  /// [eventId] is the ID of the event being timestamped.
  static Event createAttestation({
    required String privateKey,
    required String eventId,
    required String ots,
    String? relayUrl,
  }) {
    return Event.sign(
      kind: EventKind.openTimestamps,
      content: ots,
      tags: [
        ['e', eventId, relayUrl ?? ''],
      ],
      privateKey: privateKey,
    );
  }

  /// Get the timestamped event ID from an attestation.
  static String? getTimestampedEventId(Event event) {
    if (event.kind != EventKind.openTimestamps) return null;
    return event.getFirstTagValue('e');
  }

  /// Get the OTS proof from an attestation.
  static String? getOtsProof(Event event) {
    if (event.kind != EventKind.openTimestamps) return null;
    return event.content.isNotEmpty ? event.content : null;
  }
}
