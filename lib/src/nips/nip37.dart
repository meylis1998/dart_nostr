import '../core/event.dart';

/// NIP-37: Draft Events.
///
/// Provides conventions for storing draft versions of events
/// before publishing them. Drafts use kind 31234 (addressable).
class Nip37 {
  const Nip37._();

  static const int draftKind = 31234;

  /// Create a draft event.
  ///
  /// [targetKind] is the kind of event this draft will become.
  /// [identifier] is the d-tag for the draft (unique per user).
  static Event createDraft({
    required String privateKey,
    required int targetKind,
    required String identifier,
    required String content,
    List<List<String>> targetTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['k', targetKind.toString()],
      ...targetTags,
    ];

    return Event.sign(
      kind: draftKind,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse the target kind from a draft event.
  static int? getTargetKind(Event draft) {
    final k = draft.getFirstTagValue('k');
    return k != null ? int.tryParse(k) : null;
  }

  /// Check if an event is a draft.
  static bool isDraft(Event event) => event.kind == draftKind;
}
