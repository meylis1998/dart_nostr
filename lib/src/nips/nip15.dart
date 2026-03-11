import 'dart:convert';

import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-15: Nostr Marketplace.
///
/// Defines stalls (kind 30017), products (kind 30018), and marketplace
/// UI/UX (kind 30019) for decentralized e-commerce.
class Nip15 {
  const Nip15._();

  /// Create a stall listing.
  static Event createStall({
    required String privateKey,
    required String identifier,
    required String name,
    String? description,
    String? currency,
    List<ShippingMethod> shipping = const [],
  }) {
    final content = jsonEncode({
      'id': identifier,
      'name': name,
      if (description != null) 'description': description,
      if (currency != null) 'currency': currency,
      'shipping': shipping.map((s) => s.toJson()).toList(),
    });

    return Event.sign(
      kind: EventKind.stall,
      content: content,
      tags: [
        ['d', identifier],
      ],
      privateKey: privateKey,
    );
  }

  /// Create a product listing.
  static Event createProduct({
    required String privateKey,
    required String identifier,
    required String stallId,
    required String name,
    required num price,
    String? description,
    String? currency,
    int? quantity,
    List<String> images = const [],
    List<String> categories = const [],
  }) {
    final content = jsonEncode({
      'id': identifier,
      'stall_id': stallId,
      'name': name,
      'price': price,
      if (description != null) 'description': description,
      if (currency != null) 'currency': currency,
      if (quantity != null) 'quantity': quantity,
      if (images.isNotEmpty) 'images': images,
      if (categories.isNotEmpty) 'categories': categories,
    });

    return Event.sign(
      kind: EventKind.product,
      content: content,
      tags: [
        ['d', identifier],
        for (final cat in categories) ['t', cat],
      ],
      privateKey: privateKey,
    );
  }

  /// Parse product data from a product event.
  static Map<String, dynamic>? parseProduct(Event event) {
    if (event.kind != EventKind.product) return null;
    try {
      return jsonDecode(event.content) as Map<String, dynamic>;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// Parse stall data from a stall event.
  static Map<String, dynamic>? parseStall(Event event) {
    if (event.kind != EventKind.stall) return null;
    try {
      return jsonDecode(event.content) as Map<String, dynamic>;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}

/// A shipping method for a stall.
class ShippingMethod {
  final String id;
  final String name;
  final num cost;
  final List<String>? countries;

  const ShippingMethod({
    required this.id,
    required this.name,
    required this.cost,
    this.countries,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'cost': cost,
    if (countries != null) 'countries': countries,
  };
}
