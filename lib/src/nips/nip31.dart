import '../core/event.dart';

/// NIP-31: Dealing with Unknown Events.
///
/// The `alt` tag provides a human-readable description of an event's purpose,
/// allowing clients that don't understand the event kind to display something
/// meaningful instead of ignoring it entirely.
class Nip31 {
  const Nip31._();

  /// Create an alt tag.
  static List<String> createAltTag(String description) => ['alt', description];

  /// Get the alt description from an event.
  static String? getAltDescription(Event event) =>
      event.getFirstTagValue('alt');

  /// Check if an event has an alt tag.
  static bool hasAltTag(Event event) => event.getFirstTagValue('alt') != null;
}
