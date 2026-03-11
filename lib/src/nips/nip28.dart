import 'dart:convert';

import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-28: Public Chat.
///
/// Defines event kinds for public chat channels:
/// - Kind 40: Channel creation
/// - Kind 41: Channel metadata
/// - Kind 42: Channel message
/// - Kind 43: Channel hide message
/// - Kind 44: Channel mute user
class Nip28 {
  const Nip28._();

  /// Create a new public chat channel.
  static Event createChannel({
    required String privateKey,
    required String name,
    String? about,
    String? picture,
    Map<String, dynamic> additionalMetadata = const {},
  }) {
    final metadata = {
      'name': name,
      if (about != null) 'about': about,
      if (picture != null) 'picture': picture,
      ...additionalMetadata,
    };

    return Event.sign(
      kind: EventKind.channelCreation,
      content: jsonEncode(metadata),
      tags: [],
      privateKey: privateKey,
    );
  }

  /// Update channel metadata.
  static Event updateChannelMetadata({
    required String privateKey,
    required String channelCreateEventId,
    required String name,
    String? about,
    String? picture,
    String? relayUrl,
  }) {
    final metadata = {
      'name': name,
      if (about != null) 'about': about,
      if (picture != null) 'picture': picture,
    };

    return Event.sign(
      kind: EventKind.channelMetadata,
      content: jsonEncode(metadata),
      tags: [
        ['e', channelCreateEventId, relayUrl ?? ''],
      ],
      privateKey: privateKey,
    );
  }

  /// Send a message to a channel.
  static Event sendChannelMessage({
    required String privateKey,
    required String channelCreateEventId,
    required String content,
    String? relayUrl,
    String? replyToMessageId,
    String? replyToAuthor,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['e', channelCreateEventId, relayUrl ?? '', 'root'],
      if (replyToMessageId != null)
        ['e', replyToMessageId, relayUrl ?? '', 'reply'],
      if (replyToAuthor != null) ['p', replyToAuthor],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.channelMessage,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Hide a channel message (channel moderator action).
  static Event hideChannelMessage({
    required String privateKey,
    required String messageEventId,
    String reason = '',
  }) {
    return Event.sign(
      kind: EventKind.channelHideMessage,
      content: reason.isNotEmpty ? jsonEncode({'reason': reason}) : '',
      tags: [
        ['e', messageEventId],
      ],
      privateKey: privateKey,
    );
  }

  /// Mute a user in a channel (channel moderator action).
  static Event muteChannelUser({
    required String privateKey,
    required String userPubkey,
    String reason = '',
  }) {
    return Event.sign(
      kind: EventKind.channelMuteUser,
      content: reason.isNotEmpty ? jsonEncode({'reason': reason}) : '',
      tags: [
        ['p', userPubkey],
      ],
      privateKey: privateKey,
    );
  }

  /// Parse channel metadata from a channel creation or metadata event.
  static ChannelMetadata? parseChannelMetadata(Event event) {
    try {
      final json = jsonDecode(event.content) as Map<String, dynamic>;
      return ChannelMetadata(
        name: json['name'] as String? ?? '',
        about: json['about'] as String?,
        picture: json['picture'] as String?,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}

/// Channel metadata.
class ChannelMetadata {
  final String name;
  final String? about;
  final String? picture;

  const ChannelMetadata({required this.name, this.about, this.picture});
}
