/// NIP-50: Search Capability.
///
/// Extends filters with a `search` field for full-text search on relays
/// that support it. Check NIP-11 relay info for `supported_nips` containing 50.
class Nip50 {
  const Nip50._();

  /// Create a search filter.
  ///
  /// The [query] supports basic text search. Some relays support
  /// advanced operators like `include:spam` or `domain:example.com`.
  static Map<String, dynamic> createSearchFilter({
    required String query,
    List<int>? kinds,
    List<String>? authors,
    int? since,
    int? until,
    int? limit,
  }) {
    final filter = <String, dynamic>{'search': query};

    if (kinds != null) filter['kinds'] = kinds;
    if (authors != null) filter['authors'] = authors;
    if (since != null) filter['since'] = since;
    if (until != null) filter['until'] = until;
    if (limit != null) filter['limit'] = limit;

    return filter;
  }

  /// Create a text note search filter.
  static Map<String, dynamic> searchTextNotes(String query, {int? limit}) {
    return createSearchFilter(query: query, kinds: [1], limit: limit);
  }

  /// Create a profile search filter.
  static Map<String, dynamic> searchProfiles(String query, {int? limit}) {
    return createSearchFilter(query: query, kinds: [0], limit: limit);
  }

  /// Create a long-form content search filter.
  static Map<String, dynamic> searchArticles(String query, {int? limit}) {
    return createSearchFilter(query: query, kinds: [30023], limit: limit);
  }
}
