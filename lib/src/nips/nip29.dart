import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-29: Relay-based Groups.
///
/// Defines group chat events (kinds 9-12) and group admin events
/// (kinds 9000-9030) for relay-managed chat groups.
class Nip29 {
  const Nip29._();

  /// Create a group chat message.
  static Event createGroupMessage({
    required String privateKey,
    required String groupId,
    required String content,
    String? replyToEventId,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['h', groupId],
      if (replyToEventId != null) ['e', replyToEventId, '', 'reply'],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.groupChatMessage,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a group thread.
  static Event createGroupThread({
    required String privateKey,
    required String groupId,
    required String content,
    String? subject,
  }) {
    final tags = <List<String>>[
      ['h', groupId],
      if (subject != null) ['subject', subject],
    ];

    return Event.sign(
      kind: EventKind.groupThread,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a group thread reply.
  static Event createGroupThreadReply({
    required String privateKey,
    required String groupId,
    required String content,
    required String threadRootEventId,
    String? replyToEventId,
  }) {
    final tags = <List<String>>[
      ['h', groupId],
      ['e', threadRootEventId, '', 'root'],
      if (replyToEventId != null) ['e', replyToEventId, '', 'reply'],
    ];

    return Event.sign(
      kind: EventKind.groupThreadReply,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  // ============================================================
  // Admin actions (kinds 9000-9030)
  // ============================================================

  /// Admin: Add user to group.
  static Event adminAddUser({
    required String privateKey,
    required String groupId,
    required String userPubkey,
  }) {
    return _adminAction(
      privateKey: privateKey,
      kind: 9000,
      groupId: groupId,
      tags: [
        ['p', userPubkey],
      ],
    );
  }

  /// Admin: Remove user from group.
  static Event adminRemoveUser({
    required String privateKey,
    required String groupId,
    required String userPubkey,
  }) {
    return _adminAction(
      privateKey: privateKey,
      kind: 9001,
      groupId: groupId,
      tags: [
        ['p', userPubkey],
      ],
    );
  }

  /// Admin: Edit group metadata.
  static Event adminEditMetadata({
    required String privateKey,
    required String groupId,
    String? name,
    String? about,
    String? picture,
  }) {
    final tags = <List<String>>[
      if (name != null) ['name', name],
      if (about != null) ['about', about],
      if (picture != null) ['picture', picture],
    ];

    return _adminAction(
      privateKey: privateKey,
      kind: 9002,
      groupId: groupId,
      tags: tags,
    );
  }

  /// Admin: Delete event from group.
  static Event adminDeleteEvent({
    required String privateKey,
    required String groupId,
    required String eventId,
  }) {
    return _adminAction(
      privateKey: privateKey,
      kind: 9005,
      groupId: groupId,
      tags: [
        ['e', eventId],
      ],
    );
  }

  /// Admin: Add permission to a user (kind 9003).
  static Event adminAddPermission({
    required String privateKey,
    required String groupId,
    required String userPubkey,
    required String permission,
  }) {
    return _adminAction(
      privateKey: privateKey,
      kind: 9003,
      groupId: groupId,
      tags: [
        ['permission', permission, userPubkey],
      ],
    );
  }

  /// Admin: Remove permission from a user (kind 9004).
  static Event adminRemovePermission({
    required String privateKey,
    required String groupId,
    required String userPubkey,
    required String permission,
  }) {
    return _adminAction(
      privateKey: privateKey,
      kind: 9004,
      groupId: groupId,
      tags: [
        ['permission', permission, userPubkey],
      ],
    );
  }

  /// Admin: Create a new group (kind 9006).
  static Event adminCreateGroup({
    required String privateKey,
    required String groupId,
  }) {
    return _adminAction(privateKey: privateKey, kind: 9006, groupId: groupId);
  }

  /// Admin: Delete a group (kind 9007).
  static Event adminDeleteGroup({
    required String privateKey,
    required String groupId,
  }) {
    return _adminAction(privateKey: privateKey, kind: 9007, groupId: groupId);
  }

  /// Admin: Create an invite code for a group (kind 9008).
  static Event adminCreateInvite({
    required String privateKey,
    required String groupId,
    required String code,
  }) {
    return _adminAction(
      privateKey: privateKey,
      kind: 9008,
      groupId: groupId,
      tags: [
        ['code', code],
      ],
    );
  }

  /// Admin: Delete an invite code from a group (kind 9009).
  static Event adminDeleteInvite({
    required String privateKey,
    required String groupId,
    required String code,
  }) {
    return _adminAction(
      privateKey: privateKey,
      kind: 9009,
      groupId: groupId,
      tags: [
        ['code', code],
      ],
    );
  }

  /// Admin: Set the relay for a group (kind 9021).
  static Event adminSetRelay({
    required String privateKey,
    required String groupId,
    required String relayUrl,
  }) {
    return _adminAction(
      privateKey: privateKey,
      kind: 9021,
      groupId: groupId,
      tags: [
        ['relay', relayUrl],
      ],
    );
  }

  /// Admin: Set the name for a group (kind 9022).
  static Event adminSetName({
    required String privateKey,
    required String groupId,
    required String name,
  }) {
    return _adminAction(
      privateKey: privateKey,
      kind: 9022,
      groupId: groupId,
      tags: [
        ['name', name],
      ],
    );
  }

  static Event _adminAction({
    required String privateKey,
    required int kind,
    required String groupId,
    List<List<String>> tags = const [],
  }) {
    return Event.sign(
      kind: kind,
      content: '',
      tags: [
        ['h', groupId],
        ...tags,
      ],
      privateKey: privateKey,
    );
  }

  /// Get the group ID from an event.
  static String? getGroupId(Event event) => event.getFirstTagValue('h');
}
