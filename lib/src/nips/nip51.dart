import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-51: Lists.
///
/// Defines various list types using both replaceable and addressable events
/// for organizing collections of pubkeys, events, relays, and more.
class Nip51 {
  const Nip51._();

  // ============================================================
  // Mute List (kind 10000)
  // ============================================================

  /// Create a mute list.
  static Event createMuteList({
    required String privateKey,
    List<String> pubkeys = const [],
    List<String> eventIds = const [],
    List<String> hashtags = const [],
    List<String> words = const [],
  }) {
    return _createList(
      privateKey: privateKey,
      kind: EventKind.muteList,
      pubkeys: pubkeys,
      eventIds: eventIds,
      hashtags: hashtags,
      words: words,
    );
  }

  // ============================================================
  // Pin List (kind 10001)
  // ============================================================

  /// Create a pin list of events.
  static Event createPinList({
    required String privateKey,
    required List<String> eventIds,
  }) {
    return _createList(
      privateKey: privateKey,
      kind: EventKind.pinList,
      eventIds: eventIds,
    );
  }

  // ============================================================
  // Bookmark List (kind 10003)
  // ============================================================

  /// Create a bookmark list.
  static Event createBookmarkList({
    required String privateKey,
    List<String> eventIds = const [],
    List<String> coordinates = const [],
    List<String> urls = const [],
    List<String> hashtags = const [],
  }) {
    final tags = <List<String>>[
      for (final id in eventIds) ['e', id],
      for (final coord in coordinates) ['a', coord],
      for (final url in urls) ['r', url],
      for (final tag in hashtags) ['t', tag],
    ];

    return Event.sign(
      kind: EventKind.bookmarkList,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  // ============================================================
  // Interests List (kind 10015)
  // ============================================================

  /// Create an interests list (hashtags the user is interested in).
  static Event createInterestsList({
    required String privateKey,
    required List<String> hashtags,
    List<String> coordinates = const [],
  }) {
    final tags = <List<String>>[
      for (final tag in hashtags) ['t', tag],
      for (final coord in coordinates) ['a', coord],
    ];

    return Event.sign(
      kind: EventKind.interestsList,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  // ============================================================
  // Follow Sets (kind 30000)
  // ============================================================

  /// Create a follow set (named group of followed pubkeys).
  static Event createFollowSet({
    required String privateKey,
    required String identifier,
    required String title,
    required List<String> pubkeys,
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['title', title],
      for (final pk in pubkeys) ['p', pk],
    ];

    return Event.sign(
      kind: EventKind.followSets,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  // ============================================================
  // Relay Sets (kind 30002)
  // ============================================================

  /// Create a relay set.
  static Event createRelaySet({
    required String privateKey,
    required String identifier,
    required String title,
    required List<String> relayUrls,
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['title', title],
      for (final url in relayUrls) ['relay', url],
    ];

    return Event.sign(
      kind: EventKind.relaySets,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  // ============================================================
  // Bookmark Sets (kind 30003)
  // ============================================================

  /// Create a bookmark set (named collection of bookmarks).
  static Event createBookmarkSet({
    required String privateKey,
    required String identifier,
    required String title,
    List<String> eventIds = const [],
    List<String> coordinates = const [],
    List<String> urls = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['title', title],
      for (final id in eventIds) ['e', id],
      for (final coord in coordinates) ['a', coord],
      for (final url in urls) ['r', url],
    ];

    return Event.sign(
      kind: EventKind.bookmarkSets,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  // ============================================================
  // Curation Sets (kind 30004)
  // ============================================================

  /// Create a curation set (curated collection of articles/content).
  static Event createCurationSet({
    required String privateKey,
    required String identifier,
    required String title,
    required List<String> coordinates,
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['title', title],
      for (final coord in coordinates) ['a', coord],
    ];

    return Event.sign(
      kind: EventKind.curationSets,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  // ============================================================
  // Generic List (kind 30001)
  // ============================================================

  /// Create a generic named list.
  static Event createGenericList({
    required String privateKey,
    required String identifier,
    required String title,
    required List<List<String>> items,
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['title', title],
      ...items,
    ];

    return Event.sign(
      kind: EventKind.genericList,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  // ============================================================
  // Parsing helpers
  // ============================================================

  /// Parse pubkeys from a list event.
  static List<String> parsePubkeys(Event event) {
    return event
        .getTagsByName('p')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();
  }

  /// Parse event IDs from a list event.
  static List<String> parseEventIds(Event event) {
    return event
        .getTagsByName('e')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();
  }

  /// Parse hashtags from a list event.
  static List<String> parseHashtags(Event event) {
    return event
        .getTagsByName('t')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();
  }

  /// Parse coordinates from a list event.
  static List<String> parseCoordinates(Event event) {
    return event
        .getTagsByName('a')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();
  }

  /// Parse relay URLs from a list event.
  static List<String> parseRelayUrls(Event event) {
    return event
        .getTagsByName('relay')
        .where((t) => t.length >= 2)
        .map((t) => t[1])
        .toList();
  }

  /// Get the title of a named list.
  static String? getTitle(Event event) => event.getFirstTagValue('title');

  // ============================================================
  // Internal helpers
  // ============================================================

  static Event _createList({
    required String privateKey,
    required int kind,
    List<String> pubkeys = const [],
    List<String> eventIds = const [],
    List<String> hashtags = const [],
    List<String> words = const [],
  }) {
    final tags = <List<String>>[
      for (final pk in pubkeys) ['p', pk],
      for (final id in eventIds) ['e', id],
      for (final tag in hashtags) ['t', tag],
      for (final word in words) ['word', word],
    ];

    return Event.sign(
      kind: kind,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }
}
