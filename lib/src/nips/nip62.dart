import '../core/event.dart';

/// NIP-62: Request to Vanish.
///
/// Allows users to signal that they wish all their data to be deleted
/// from relays. Uses kind 62 events with specific tags.
class Nip62 {
  const Nip62._();

  static const int vanishKind = 62;

  /// Create a vanish request event.
  ///
  /// This signals to relays that the user wants all their events deleted.
  static Event createVanishRequest({
    required String privateKey,
    String reason = '',
    List<String> relayUrls = const [],
  }) {
    final tags = <List<String>>[
      for (final relay in relayUrls) ['relay', relay],
    ];

    return Event.sign(
      kind: vanishKind,
      content: reason,
      tags: tags,
      privateKey: privateKey,
    );
  }
}
