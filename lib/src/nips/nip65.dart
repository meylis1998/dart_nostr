import '../core/event.dart';
import '../core/event_kind.dart';
import '../core/filter.dart';

/// NIP-65: Relay List Metadata.
///
/// Kind 10002 replaceable events that advertise a user's preferred relays
/// and their read/write policies.
class Nip65 {
  const Nip65._();

  /// Create a relay list metadata event.
  static Event createRelayList({
    required String privateKey,
    required List<RelayListEntry> relays,
  }) {
    final tags = relays.map((r) {
      final tag = ['r', r.url];
      if (r.marker != null) tag.add(r.marker!);
      return tag;
    }).toList();

    return Event.sign(
      kind: EventKind.relayListMetadata,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse relay list from a kind 10002 event.
  static List<RelayListEntry> parseRelayList(Event event) {
    if (event.kind != EventKind.relayListMetadata) {
      throw ArgumentError('Expected kind ${EventKind.relayListMetadata}');
    }

    return event.getTagsByName('r').where((tag) => tag.length >= 2).map((tag) {
      final url = tag[1];
      final marker = tag.length > 2 ? tag[2] : null;
      return RelayListEntry(url: url, marker: marker);
    }).toList();
  }

  /// Get read relays from a relay list.
  static List<String> getReadRelays(List<RelayListEntry> relays) {
    return relays
        .where((r) => r.marker == null || r.marker == 'read')
        .map((r) => r.url)
        .toList();
  }

  /// Get write relays from a relay list.
  static List<String> getWriteRelays(List<RelayListEntry> relays) {
    return relays
        .where((r) => r.marker == null || r.marker == 'write')
        .map((r) => r.url)
        .toList();
  }

  /// Create a filter to fetch a user's relay list.
  static Filter relayListFilter(String pubkey) {
    return Filter(kinds: [EventKind.relayListMetadata], authors: [pubkey]);
  }
}

/// An entry in a relay list.
class RelayListEntry {
  final String url;

  /// null = read+write, "read" = read only, "write" = write only.
  final String? marker;

  const RelayListEntry({required this.url, this.marker});

  bool get isRead => marker == null || marker == 'read';
  bool get isWrite => marker == null || marker == 'write';

  @override
  String toString() => 'RelayListEntry($url, marker: $marker)';
}
