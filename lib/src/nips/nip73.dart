/// NIP-73: External Content IDs.
///
/// Tags events with external content identifiers (ISBN, DOI, URL, geohash,
/// podcast GUIDs, blockchain transactions, etc.) for cross-referencing.
class Nip73 {
  const Nip73._();

  /// Create a generic external content ID tag.
  static List<String> createContentTag(String type, String id) => [
    'i',
    '$type:$id',
  ];

  /// Create an ISBN tag (normalized: hyphens removed).
  static List<String> createIsbnTag(String isbn) => [
    'i',
    'isbn:${isbn.replaceAll('-', '')}',
  ];

  /// Create a geohash tag (lowercase).
  static List<String> createGeoTag(String geohash) => [
    'i',
    'geo:${geohash.toLowerCase()}',
  ];

  /// Create an ISO 3166-1 alpha-2 country tag (uppercase).
  static List<String> createCountryTag(String code) => [
    'i',
    'iso3166:${code.toUpperCase()}',
  ];

  /// Create a DOI tag (lowercase).
  static List<String> createDoiTag(String doi) => [
    'i',
    'doi:${doi.toLowerCase()}',
  ];

  /// Create a hashtag content ID.
  static List<String> createHashtagTag(String tag) => [
    'i',
    '#${tag.toLowerCase()}',
  ];

  /// Create a URL content ID tag with accompanying `k` tag.
  static List<List<String>> createUrlTags(String url) {
    final normalized = _normalizeUrl(url);
    return [
      ['i', normalized],
      ['k', 'web'],
    ];
  }

  /// Create a podcast feed GUID tag.
  static List<String> createPodcastFeedTag(String guid) => [
    'i',
    'podcast:guid:$guid',
  ];

  /// Create a podcast episode GUID tag.
  static List<String> createPodcastEpisodeTag(String guid) => [
    'i',
    'podcast:item:guid:$guid',
  ];

  /// Create a podcast publisher GUID tag.
  static List<String> createPodcastPublisherTag(String guid) => [
    'i',
    'podcast:publisher:guid:$guid',
  ];

  /// Create a blockchain transaction tag.
  static List<String> createBlockchainTxTag(
    String chain,
    String txHash, {
    String? chainId,
  }) {
    final prefix = chainId != null ? '$chain:$chainId' : chain;
    return ['i', '$prefix:$txHash'];
  }

  /// Create a blockchain address tag.
  static List<String> createBlockchainAddressTag(
    String chain,
    String address, {
    String? chainId,
  }) {
    final prefix = chainId != null ? '$chain:$chainId' : chain;
    return ['i', '$prefix:$address'];
  }

  /// Parse an external content ID from an `i` tag value.
  static ExternalContentId? parseContentId(String iTagValue) {
    if (iTagValue.startsWith('#')) {
      return ExternalContentId(type: 'hashtag', value: iTagValue.substring(1));
    }
    if (iTagValue.startsWith('http://') || iTagValue.startsWith('https://')) {
      return ExternalContentId(type: 'url', value: iTagValue);
    }
    final colonIndex = iTagValue.indexOf(':');
    if (colonIndex == -1) return null;
    return ExternalContentId(
      type: iTagValue.substring(0, colonIndex),
      value: iTagValue.substring(colonIndex + 1),
    );
  }

  /// Get the `k` tag value for a content type.
  static String? getContentIdKind(String type) {
    switch (type) {
      case 'url':
        return 'web';
      case 'podcast:guid':
      case 'podcast:item:guid':
      case 'podcast:publisher:guid':
        return 'podcast';
      default:
        return null;
    }
  }

  static String _normalizeUrl(String url) {
    var normalized = url.toLowerCase().trim();
    if (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }
}

/// Parsed external content identifier.
class ExternalContentId {
  final String type;
  final String value;

  const ExternalContentId({required this.type, required this.value});
}
