import '../core/event.dart';

/// NIP-40: Expiration Timestamp.
///
/// Adds an `expiration` tag to events, indicating when the event
/// should be considered expired and may be deleted by relays.
class Nip40 {
  const Nip40._();

  /// Create an expiration tag.
  ///
  /// [expiration] is a Unix timestamp (seconds) when the event expires.
  static List<String> createTag(int expirationTimestamp) {
    return ['expiration', expirationTimestamp.toString()];
  }

  /// Create an expiration tag from a DateTime.
  static List<String> createTagFromDateTime(DateTime expiration) {
    return createTag(expiration.millisecondsSinceEpoch ~/ 1000);
  }

  /// Create an expiration tag for a duration from now.
  static List<String> createTagFromDuration(Duration duration) {
    final expiration = DateTime.now().add(duration);
    return createTagFromDateTime(expiration);
  }

  /// Get the expiration timestamp from an event.
  static int? getExpiration(Event event) {
    final value = event.getFirstTagValue('expiration');
    if (value == null) return null;
    return int.tryParse(value);
  }

  /// Get the expiration as a DateTime.
  static DateTime? getExpirationDateTime(Event event) {
    final timestamp = getExpiration(event);
    if (timestamp == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
  }

  /// Check if an event is expired.
  static bool isExpired(Event event) {
    return event.isExpired;
  }

  /// Check if an event has an expiration tag.
  static bool hasExpiration(Event event) {
    return event.getFirstTagValue('expiration') != null;
  }
}
