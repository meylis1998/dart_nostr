import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-72: Moderated Communities.
///
/// Kind 34550 for community definitions, kind 4550 for post approvals.
class Nip72 {
  const Nip72._();

  /// Create a community definition.
  static Event createCommunity({
    required String privateKey,
    required String identifier,
    String? description,
    String? image,
    List<String> moderators = const [],
    List<String> rules = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      if (description != null) ['description', description],
      if (image != null) ['image', image],
      for (final mod in moderators) ['p', mod, '', 'moderator'],
      for (final rule in rules) ['rules', rule],
    ];

    return Event.sign(
      kind: EventKind.communityDefinition,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a community post approval.
  static Event approvePost({
    required String privateKey,
    required String communityCoordinate,
    required Event originalEvent,
  }) {
    final tags = <List<String>>[
      ['a', communityCoordinate],
      ['e', originalEvent.id],
      ['p', originalEvent.pubkey],
      ['k', originalEvent.kind.toString()],
    ];

    return Event.sign(
      kind: EventKind.communityPostApproval,
      content: originalEvent.toJsonString(),
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Get moderators from a community definition.
  static List<String> getModerators(Event event) {
    return event
        .getTagsByName('p')
        .where((t) => t.length >= 4 && t[3] == 'moderator')
        .map((t) => t[1])
        .toList();
  }
}
