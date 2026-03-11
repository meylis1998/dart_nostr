import '../core/event.dart';

/// NIP-36: Sensitive Content / Content Warning.
///
/// Adds a `content-warning` tag to events that contain sensitive material,
/// allowing clients to hide content behind a warning.
class Nip36 {
  const Nip36._();

  /// Create a content warning tag.
  static List<String> createTag([String reason = '']) {
    return ['content-warning', reason];
  }

  /// Check if an event has a content warning.
  static bool hasContentWarning(Event event) {
    return event.tags.any((t) => t.isNotEmpty && t[0] == 'content-warning');
  }

  /// Get the content warning reason from an event.
  static String? getContentWarning(Event event) {
    for (final tag in event.tags) {
      if (tag.isNotEmpty && tag[0] == 'content-warning') {
        return tag.length > 1 ? tag[1] : '';
      }
    }
    return null;
  }
}
