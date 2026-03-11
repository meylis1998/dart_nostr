import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-42: Authentication of Clients to Relays.
///
/// Allows relays to request authentication and clients to respond
/// with signed auth events (kind 22242).
class Nip42 {
  const Nip42._();

  /// Create an authentication event in response to a relay AUTH challenge.
  ///
  /// [challenge] is the challenge string from the relay's AUTH message.
  /// [relayUrl] is the URL of the relay being authenticated to.
  static Event createAuthEvent({
    required String privateKey,
    required String challenge,
    required String relayUrl,
  }) {
    return Event.sign(
      kind: EventKind.clientAuth,
      content: '',
      tags: [
        ['relay', relayUrl],
        ['challenge', challenge],
      ],
      privateKey: privateKey,
    );
  }

  /// Validate an auth event structure.
  static bool isValidAuthEvent(
    Event event,
    String expectedChallenge,
    String expectedRelay,
  ) {
    if (event.kind != EventKind.clientAuth) return false;

    final challenge = event.getFirstTagValue('challenge');
    final relay = event.getFirstTagValue('relay');

    if (challenge != expectedChallenge) return false;
    if (relay != expectedRelay) return false;

    // Verify the event is recent (within 10 minutes)
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if ((now - event.createdAt).abs() > 600) return false;

    return event.verify();
  }
}
