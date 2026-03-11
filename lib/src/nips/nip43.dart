import '../core/event.dart';

/// NIP-43: Relay Access Metadata and Requests.
///
/// Defines relay membership management events including membership lists,
/// join/leave requests, and admin add/remove operations. All events
/// require the NIP-70 protected tag `["-"]`.
class Nip43 {
  const Nip43._();

  /// Event kinds.
  static const int membershipListKind = 13534;
  static const int addUserKind = 8000;
  static const int removeUserKind = 8001;
  static const int joinRequestKind = 28934;
  static const int inviteResponseKind = 28935;
  static const int leaveRequestKind = 28936;

  /// Create a membership list event (kind 13534).
  /// This event is signed by the relay's key.
  static Event createMembershipList({
    required String relayPrivateKey,
    required List<String> memberPubkeys,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['-'],
      for (final pk in memberPubkeys) ['p', pk],
      ...additionalTags,
    ];

    return Event.sign(
      kind: membershipListKind,
      content: '',
      tags: tags,
      privateKey: relayPrivateKey,
    );
  }

  /// Parse member pubkeys from a membership list event.
  static List<String> parseMembershipList(Event event) {
    return event
        .getTagsByName('p')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();
  }

  /// Create a join request (kind 28934).
  static Event createJoinRequest({
    required String privateKey,
    String? inviteCode,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['-'],
      if (inviteCode != null) ['claim', inviteCode],
      ...additionalTags,
    ];

    return Event.sign(
      kind: joinRequestKind,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a leave request (kind 28936).
  static Event createLeaveRequest({
    required String privateKey,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['-'],
      ...additionalTags,
    ];

    return Event.sign(
      kind: leaveRequestKind,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create an add-user event (kind 8000). Signed by relay operator.
  static Event createAddUser({
    required String relayPrivateKey,
    required String userPubkey,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['-'],
      ['p', userPubkey],
      ...additionalTags,
    ];

    return Event.sign(
      kind: addUserKind,
      content: '',
      tags: tags,
      privateKey: relayPrivateKey,
    );
  }

  /// Create a remove-user event (kind 8001). Signed by relay operator.
  static Event createRemoveUser({
    required String relayPrivateKey,
    required String userPubkey,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['-'],
      ['p', userPubkey],
      ...additionalTags,
    ];

    return Event.sign(
      kind: removeUserKind,
      content: '',
      tags: tags,
      privateKey: relayPrivateKey,
    );
  }

  /// Create an invite response (kind 28935). Signed by relay.
  static Event createInviteResponse({
    required String relayPrivateKey,
    required String inviteCode,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['-'],
      ['claim', inviteCode],
      ...additionalTags,
    ];

    return Event.sign(
      kind: inviteResponseKind,
      content: '',
      tags: tags,
      privateKey: relayPrivateKey,
    );
  }
}
