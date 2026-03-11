import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-78: Application-specific Data.
///
/// Kind 30078 addressable events for storing arbitrary
/// application-specific data on relays.
class Nip78 {
  const Nip78._();

  /// Create an application-specific data event.
  static Event createAppData({
    required String privateKey,
    required String identifier,
    required String content,
    List<List<String>> additionalTags = const [],
  }) {
    return Event.sign(
      kind: EventKind.appSpecificData,
      content: content,
      tags: [
        ['d', identifier],
        ...additionalTags,
      ],
      privateKey: privateKey,
    );
  }

  /// Get the app data identifier.
  static String? getIdentifier(Event event) => event.dTag;
}
