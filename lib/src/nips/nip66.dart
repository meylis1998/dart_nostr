import '../core/event.dart';

/// NIP-66: Relay Discovery and Liveness Monitoring.
///
/// Kind 30166 (addressable) for relay discovery/monitoring data,
/// and kind 10166 for monitor announcements.
class Nip66 {
  const Nip66._();

  static const int relayDiscoveryKind = 30166;
  static const int monitorAnnouncementKind = 10166;

  /// Create a relay discovery event (kind 30166).
  static Event createRelayDiscoveryEvent({
    required String privateKey,
    required String relayUrl,
    int? rttOpen,
    int? rttRead,
    int? rttWrite,
    String? network,
    String? relayType,
    List<int> supportedNips = const [],
    List<String> requirements = const [],
    List<String> topics = const [],
    List<int> kinds = const [],
    String? geohash,
    String? nip11Content,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', relayUrl],
      if (rttOpen != null) ['rtt-open', rttOpen.toString()],
      if (rttRead != null) ['rtt-read', rttRead.toString()],
      if (rttWrite != null) ['rtt-write', rttWrite.toString()],
      if (network != null) ['n', network],
      if (relayType != null) ['T', relayType],
      for (final nip in supportedNips) ['N', nip.toString()],
      for (final req in requirements) ['R', req],
      for (final topic in topics) ['t', topic],
      for (final kind in kinds) ['k', kind.toString()],
      if (geohash != null) ['g', geohash],
      ...additionalTags,
    ];

    return Event.sign(
      kind: relayDiscoveryKind,
      content: nip11Content ?? '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a monitor announcement event (kind 10166).
  static Event createMonitorAnnouncement({
    required String privateKey,
    required int frequency,
    Map<String, int> timeouts = const {},
    List<String> checks = const [],
    String? geohash,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['frequency', frequency.toString()],
      for (final entry in timeouts.entries)
        ['timeout', entry.key, entry.value.toString()],
      for (final check in checks) ['c', check],
      if (geohash != null) ['g', geohash],
      ...additionalTags,
    ];

    return Event.sign(
      kind: monitorAnnouncementKind,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse relay discovery data from a kind 30166 event.
  static RelayDiscoveryData parseRelayDiscovery(Event event) {
    return RelayDiscoveryData(
      relayUrl: event.getFirstTagValue('d') ?? '',
      rttOpen: _parseInt(event, 'rtt-open'),
      rttRead: _parseInt(event, 'rtt-read'),
      rttWrite: _parseInt(event, 'rtt-write'),
      network: event.getFirstTagValue('n'),
      relayType: event.getFirstTagValue('T'),
      supportedNips: event
          .getTagsByName('N')
          .map((t) => int.tryParse(t.length > 1 ? t[1] : '') ?? 0)
          .where((n) => n > 0)
          .toList(),
      requirements: event
          .getTagsByName('R')
          .where((t) => t.length >= 2)
          .map((t) => t[1])
          .toList(),
      topics: event
          .getTagsByName('t')
          .where((t) => t.length >= 2)
          .map((t) => t[1])
          .toList(),
      geohash: event.getFirstTagValue('g'),
      nip11Content: event.content.isNotEmpty ? event.content : null,
    );
  }

  /// Parse monitor data from a kind 10166 event.
  static MonitorData parseMonitorAnnouncement(Event event) {
    final timeouts = <String, int>{};
    for (final tag in event.getTagsByName('timeout')) {
      if (tag.length >= 3) {
        final ms = int.tryParse(tag[2]);
        if (ms != null) timeouts[tag[1]] = ms;
      }
    }

    return MonitorData(
      frequency: int.tryParse(event.getFirstTagValue('frequency') ?? '') ?? 0,
      timeouts: timeouts,
      checks: event
          .getTagsByName('c')
          .where((t) => t.length >= 2)
          .map((t) => t[1])
          .toList(),
      geohash: event.getFirstTagValue('g'),
    );
  }

  static int? _parseInt(Event event, String tagName) =>
      int.tryParse(event.getFirstTagValue(tagName) ?? '');
}

/// Parsed relay discovery data.
class RelayDiscoveryData {
  final String relayUrl;
  final int? rttOpen;
  final int? rttRead;
  final int? rttWrite;
  final String? network;
  final String? relayType;
  final List<int> supportedNips;
  final List<String> requirements;
  final List<String> topics;
  final String? geohash;
  final String? nip11Content;

  const RelayDiscoveryData({
    required this.relayUrl,
    this.rttOpen,
    this.rttRead,
    this.rttWrite,
    this.network,
    this.relayType,
    this.supportedNips = const [],
    this.requirements = const [],
    this.topics = const [],
    this.geohash,
    this.nip11Content,
  });
}

/// Parsed monitor announcement data.
class MonitorData {
  final int frequency;
  final Map<String, int> timeouts;
  final List<String> checks;
  final String? geohash;

  const MonitorData({
    required this.frequency,
    this.timeouts = const {},
    this.checks = const [],
    this.geohash,
  });
}
