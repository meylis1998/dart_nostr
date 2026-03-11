import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-99: Classified Listings.
///
/// Kind 30402 addressable events for classified ads/listings.
class Nip99 {
  const Nip99._();

  /// Create a classified listing.
  static Event createListing({
    required String privateKey,
    required String identifier,
    required String title,
    required String content,
    String? summary,
    String? price,
    String? currency,
    String? location,
    String? image,
    List<String> hashtags = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['title', title],
      if (summary != null) ['summary', summary],
      if (price != null) ['price', price, currency ?? ''],
      if (location != null) ['location', location],
      if (image != null) ['image', image],
      for (final tag in hashtags) ['t', tag],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.classifiedListing,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a draft classified listing.
  static Event createDraftListing({
    required String privateKey,
    required String identifier,
    required String title,
    required String content,
    String? price,
    String? currency,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['title', title],
      if (price != null) ['price', price, currency ?? ''],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.draftClassifiedListing,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse listing data.
  static ListingData parseListing(Event event) {
    final priceTag = event.getTagsByName('price');
    return ListingData(
      identifier: event.dTag ?? '',
      title: event.getFirstTagValue('title') ?? '',
      summary: event.getFirstTagValue('summary'),
      price: priceTag.isNotEmpty && priceTag[0].length > 1
          ? priceTag[0][1]
          : null,
      currency: priceTag.isNotEmpty && priceTag[0].length > 2
          ? priceTag[0][2]
          : null,
      location: event.getFirstTagValue('location'),
      image: event.getFirstTagValue('image'),
      content: event.content,
    );
  }
}

/// Parsed listing data.
class ListingData {
  final String identifier;
  final String title;
  final String? summary;
  final String? price;
  final String? currency;
  final String? location;
  final String? image;
  final String content;

  const ListingData({
    required this.identifier,
    required this.title,
    this.summary,
    this.price,
    this.currency,
    this.location,
    this.image,
    required this.content,
  });
}
