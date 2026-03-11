import 'dart:convert';

import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-24: Extra Metadata Fields and Tags.
///
/// Defines additional standard metadata fields for kind 0 events
/// and common tags used across event kinds.
class Nip24 {
  const Nip24._();

  /// Create a metadata (kind 0) event with full NIP-24 fields.
  static Event createMetadata({
    required String privateKey,
    required String name,
    String? displayName,
    String? about,
    String? picture,
    String? banner,
    String? website,
    String? nip05,
    String? lud06,
    String? lud16,
    Map<String, dynamic> additionalFields = const {},
  }) {
    final metadata = {
      'name': name,
      if (displayName != null) 'display_name': displayName,
      if (about != null) 'about': about,
      if (picture != null) 'picture': picture,
      if (banner != null) 'banner': banner,
      if (website != null) 'website': website,
      if (nip05 != null) 'nip05': nip05,
      if (lud06 != null) 'lud06': lud06,
      if (lud16 != null) 'lud16': lud16,
      ...additionalFields,
    };

    return Event.sign(
      kind: EventKind.metadata,
      content: jsonEncode(metadata),
      tags: [],
      privateKey: privateKey,
    );
  }

  /// Parse metadata from a kind 0 event.
  static UserMetadata? parseMetadata(Event event) {
    if (event.kind != EventKind.metadata) return null;
    try {
      final json = jsonDecode(event.content) as Map<String, dynamic>;
      return UserMetadata(
        name: json['name'] as String?,
        displayName: json['display_name'] as String?,
        about: json['about'] as String?,
        picture: json['picture'] as String?,
        banner: json['banner'] as String?,
        website: json['website'] as String?,
        nip05: json['nip05'] as String?,
        lud06: json['lud06'] as String?,
        lud16: json['lud16'] as String?,
        rawData: json,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}

/// Parsed user metadata.
class UserMetadata {
  final String? name;
  final String? displayName;
  final String? about;
  final String? picture;
  final String? banner;
  final String? website;
  final String? nip05;
  final String? lud06;
  final String? lud16;
  final Map<String, dynamic> rawData;

  const UserMetadata({
    this.name,
    this.displayName,
    this.about,
    this.picture,
    this.banner,
    this.website,
    this.nip05,
    this.lud06,
    this.lud16,
    this.rawData = const {},
  });

  /// Get the best display name available.
  String get bestName => displayName ?? name ?? '';
}
