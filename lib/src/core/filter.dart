/// A filter for requesting events from relays, as defined by NIP-01.
///
/// Multiple conditions within a filter are combined with AND logic.
/// Multiple filters in a subscription use OR logic.
class Filter {
  /// A list of event IDs to match.
  final List<String>? ids;

  /// A list of pubkeys (authors) to match.
  final List<String>? authors;

  /// A list of event kinds to match.
  final List<int>? kinds;

  /// Generic tag filters. Keys are single-letter tag names (without #).
  /// For example, `{'e': ['<event_id>'], 'p': ['<pubkey>']}`.
  final Map<String, List<String>>? tags;

  /// Only return events at or after this Unix timestamp (inclusive).
  final int? since;

  /// Only return events at or before this Unix timestamp (inclusive).
  final int? until;

  /// Maximum number of events to return in the initial query.
  final int? limit;

  const Filter({
    this.ids,
    this.authors,
    this.kinds,
    this.tags,
    this.since,
    this.until,
    this.limit,
  });

  /// Deserialize from a JSON map.
  factory Filter.fromJson(Map<String, dynamic> json) {
    final Map<String, List<String>> parsedTags = {};

    for (final key in json.keys) {
      if (key.startsWith('#') && key.length >= 2) {
        final tagName = key.substring(1);
        final values = (json[key] as List).map((e) => e.toString()).toList();
        parsedTags[tagName] = values;
      }
    }

    return Filter(
      ids: (json['ids'] as List?)?.map((e) => e.toString()).toList(),
      authors: (json['authors'] as List?)?.map((e) => e.toString()).toList(),
      kinds: (json['kinds'] as List?)?.map((e) => e as int).toList(),
      tags: parsedTags.isEmpty ? null : parsedTags,
      since: json['since'] as int?,
      until: json['until'] as int?,
      limit: json['limit'] as int?,
    );
  }

  /// Serialize to a JSON map.
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};

    if (ids != null) map['ids'] = ids;
    if (authors != null) map['authors'] = authors;
    if (kinds != null) map['kinds'] = kinds;
    if (tags != null) {
      for (final entry in tags!.entries) {
        map['#${entry.key}'] = entry.value;
      }
    }
    if (since != null) map['since'] = since;
    if (until != null) map['until'] = until;
    if (limit != null) map['limit'] = limit;

    return map;
  }

  /// Check if an event matches this filter.
  bool matchesEvent(dynamic event) {
    // Import Event type to avoid circular dependency
    if (event is! Map<String, dynamic>) return false;

    if (ids != null && !ids!.contains(event['id'])) return false;
    if (authors != null && !authors!.contains(event['pubkey'])) return false;
    if (kinds != null && !kinds!.contains(event['kind'])) return false;

    if (since != null && (event['created_at'] as int) < since!) return false;
    if (until != null && (event['created_at'] as int) > until!) return false;

    if (tags != null) {
      final eventTags = event['tags'] as List;
      for (final entry in tags!.entries) {
        final tagName = entry.key;
        final requiredValues = entry.value;
        final matchingTags = eventTags
            .where((t) => (t as List).isNotEmpty && t[0] == tagName)
            .map((t) => (t as List).length > 1 ? t[1].toString() : '')
            .toList();
        if (!requiredValues.any((v) => matchingTags.contains(v))) {
          return false;
        }
      }
    }

    return true;
  }

  /// Create a copy of this filter with modified fields.
  Filter copyWith({
    List<String>? ids,
    List<String>? authors,
    List<int>? kinds,
    Map<String, List<String>>? tags,
    int? since,
    int? until,
    int? limit,
  }) {
    return Filter(
      ids: ids ?? this.ids,
      authors: authors ?? this.authors,
      kinds: kinds ?? this.kinds,
      tags: tags ?? this.tags,
      since: since ?? this.since,
      until: until ?? this.until,
      limit: limit ?? this.limit,
    );
  }

  @override
  String toString() =>
      'Filter(ids: $ids, authors: $authors, kinds: $kinds, tags: $tags, since: $since, until: $until, limit: $limit)';
}
