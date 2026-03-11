import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-39: External Identities in Profiles.
///
/// Allows users to link external identities (GitHub, Twitter, etc.) to
/// their Nostr profile using `i` tags in kind 0 metadata events.
class Nip39 {
  const Nip39._();

  /// Create an identity claim tag.
  ///
  /// [platform] is the platform name (e.g., "github", "twitter", "mastodon").
  /// [identity] is the username/ID on that platform.
  /// [proof] is the proof URL or identifier.
  static List<String> createIdentityTag({
    required String platform,
    required String identity,
    required String proof,
  }) {
    return ['i', '$platform:$identity', proof];
  }

  /// Parse external identities from a metadata event.
  static List<ExternalIdentity> parseIdentities(Event event) {
    if (event.kind != EventKind.metadata) return [];

    return event.getTagsByName('i').where((t) => t.length >= 3).map((t) {
      final parts = t[1].split(':');
      return ExternalIdentity(
        platform: parts[0],
        identity: parts.length > 1 ? parts.sublist(1).join(':') : '',
        proof: t[2],
      );
    }).toList();
  }

  /// Create identity tags for inclusion in a metadata event.
  static List<List<String>> createIdentityTags(
    List<ExternalIdentity> identities,
  ) {
    return identities
        .map(
          (id) => createIdentityTag(
            platform: id.platform,
            identity: id.identity,
            proof: id.proof,
          ),
        )
        .toList();
  }
}

/// An external identity claim.
class ExternalIdentity {
  final String platform;
  final String identity;
  final String proof;

  const ExternalIdentity({
    required this.platform,
    required this.identity,
    required this.proof,
  });

  @override
  String toString() => 'ExternalIdentity($platform:$identity)';
}
