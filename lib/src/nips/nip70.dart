import '../core/event.dart';

/// NIP-70: Protected Events.
///
/// Events with a `-` tag indicate they should only be published
/// to a specific relay and should not be rebroadcast.
class Nip70 {
  const Nip70._();

  /// Create a protected event tag.
  static List<String> createTag() => ['-'];

  /// Check if an event is protected.
  static bool isProtected(Event event) {
    return event.tags.any((t) => t.isNotEmpty && t[0] == '-');
  }
}
