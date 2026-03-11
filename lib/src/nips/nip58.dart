import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-58: Badges.
///
/// Defines badge definitions (kind 30009), badge awards (kind 8),
/// and profile badges (kind 30008).
class Nip58 {
  const Nip58._();

  /// Create a badge definition.
  static Event createBadgeDefinition({
    required String privateKey,
    required String identifier,
    required String name,
    String? description,
    String? image,
    String? imageDimensions,
    List<String> thumbImages = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['name', name],
      if (description != null) ['description', description],
      if (image != null)
        ['image', image, if (imageDimensions != null) imageDimensions],
      for (final thumb in thumbImages) ['thumb', thumb],
    ];

    return Event.sign(
      kind: EventKind.badgeDefinition,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a badge award.
  static Event createBadgeAward({
    required String privateKey,
    required String badgeCoordinate,
    required List<String> awardedPubkeys,
  }) {
    final tags = <List<String>>[
      ['a', badgeCoordinate],
      for (final pk in awardedPubkeys) ['p', pk],
    ];

    return Event.sign(
      kind: EventKind.badgeAward,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a profile badges event (user accepting/displaying badges).
  static Event createProfileBadges({
    required String privateKey,
    required List<ProfileBadge> badges,
  }) {
    final tags = <List<String>>[
      ['d', 'profile_badges'],
      for (final badge in badges) ...[
        ['a', badge.badgeCoordinate],
        ['e', badge.awardEventId],
      ],
    ];

    return Event.sign(
      kind: EventKind.profileBadges,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse badge definition metadata.
  static BadgeDefinition parseBadgeDefinition(Event event) {
    return BadgeDefinition(
      identifier: event.dTag ?? '',
      name: event.getFirstTagValue('name') ?? '',
      description: event.getFirstTagValue('description'),
      image: event.getFirstTagValue('image'),
    );
  }
}

/// Badge definition data.
class BadgeDefinition {
  final String identifier;
  final String name;
  final String? description;
  final String? image;

  const BadgeDefinition({
    required this.identifier,
    required this.name,
    this.description,
    this.image,
  });
}

/// A badge displayed on a profile.
class ProfileBadge {
  final String badgeCoordinate;
  final String awardEventId;

  const ProfileBadge({
    required this.badgeCoordinate,
    required this.awardEventId,
  });
}
