import '../core/event.dart';

/// NIP-14: Subject Tag in Text Events.
///
/// Adds a `subject` tag to text events, similar to email subjects.
class Nip14 {
  const Nip14._();

  /// Create a subject tag.
  static List<String> createTag(String subject) => ['subject', subject];

  /// Get the subject from an event.
  static String? getSubject(Event event) => event.getFirstTagValue('subject');

  /// Check if an event has a subject.
  static bool hasSubject(Event event) =>
      event.getFirstTagValue('subject') != null;
}
