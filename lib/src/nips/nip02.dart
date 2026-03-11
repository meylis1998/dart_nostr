import '../core/event.dart';
import '../core/event_kind.dart';
import '../core/filter.dart';

/// NIP-02: Follow List (Contact List).
///
/// Kind 3 replaceable events containing the user's follow list.
/// Tags contain ["p", pubkey, relay_url, petname] entries.
class Nip02 {
  const Nip02._();

  /// Create a follow list event.
  static Event createFollowList({
    required String privateKey,
    required List<FollowEntry> follows,
  }) {
    final tags = follows.map((f) {
      final tag = ['p', f.pubkey];
      if (f.relayUrl != null) tag.add(f.relayUrl!);
      if (f.petname != null) {
        if (f.relayUrl == null) tag.add('');
        tag.add(f.petname!);
      }
      return tag;
    }).toList();

    return Event.sign(
      kind: EventKind.followList,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse a follow list from a kind 3 event.
  static List<FollowEntry> parseFollowList(Event event) {
    if (event.kind != EventKind.followList) {
      throw ArgumentError(
        'Expected kind ${EventKind.followList}, got ${event.kind}',
      );
    }

    return event.tags
        .where((t) => t.isNotEmpty && t[0] == 'p' && t.length >= 2)
        .map(
          (t) => FollowEntry(
            pubkey: t[1],
            relayUrl: t.length > 2 && t[2].isNotEmpty ? t[2] : null,
            petname: t.length > 3 && t[3].isNotEmpty ? t[3] : null,
          ),
        )
        .toList();
  }

  /// Create a filter to fetch a user's follow list.
  static Filter followListFilter(String pubkey) {
    return Filter(kinds: [EventKind.followList], authors: [pubkey]);
  }
}

/// An entry in a follow list.
class FollowEntry {
  final String pubkey;
  final String? relayUrl;
  final String? petname;

  const FollowEntry({required this.pubkey, this.relayUrl, this.petname});

  @override
  String toString() => 'FollowEntry($pubkey, relay: $relayUrl, name: $petname)';
}
