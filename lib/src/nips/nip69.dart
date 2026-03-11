import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-69: Peer-to-peer Order Events.
///
/// Kind 38383 (addressable) for decentralized peer-to-peer trading.
/// Supports buy/sell orders with fiat currency, payment methods, and status tracking.
class Nip69 {
  const Nip69._();

  /// Create an order event (kind 38383).
  static Event createOrder({
    required String privateKey,
    required String identifier,
    required OrderType orderType,
    required String currency,
    required OrderStatus status,
    int? amount,
    String? fiatAmount,
    List<String> paymentMethods = const [],
    String? premium,
    String? network,
    String? layer,
    int? expiresAt,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['k', orderType.value],
      ['f', currency],
      ['s', status.value],
      if (amount != null) ['amt', amount.toString()],
      if (fiatAmount != null) ['fa', fiatAmount],
      for (final pm in paymentMethods) ['pm', pm],
      if (premium != null) ['premium', premium],
      if (network != null) ['network', network],
      if (layer != null) ['layer', layer],
      if (expiresAt != null) ['expiration', expiresAt.toString()],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.p2pOrder,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Update the status of an existing order.
  ///
  /// Creates a new kind 38383 event with the same identifier (d-tag),
  /// which replaces the previous version since it's an addressable event.
  static Event updateOrderStatus({
    required String privateKey,
    required P2POrder order,
    required OrderStatus newStatus,
  }) {
    return createOrder(
      privateKey: privateKey,
      identifier: order.identifier,
      orderType: order.orderType,
      currency: order.currency,
      status: newStatus,
      amount: order.amount,
      fiatAmount: order.fiatAmount,
      paymentMethods: order.paymentMethods,
      premium: order.premium,
      network: order.network,
      layer: order.layer,
      expiresAt: order.expiresAt,
    );
  }

  /// Parse an order from a kind 38383 event.
  static P2POrder parseOrder(Event event) {
    return P2POrder(
      identifier: event.getFirstTagValue('d') ?? '',
      orderType: OrderType.fromValue(event.getFirstTagValue('k') ?? ''),
      currency: event.getFirstTagValue('f') ?? '',
      status: OrderStatus.fromValue(event.getFirstTagValue('s') ?? ''),
      amount: int.tryParse(event.getFirstTagValue('amt') ?? ''),
      fiatAmount: event.getFirstTagValue('fa'),
      paymentMethods: event
          .getTagsByName('pm')
          .map((t) => t.length > 1 ? t[1] : '')
          .where((s) => s.isNotEmpty)
          .toList(),
      premium: event.getFirstTagValue('premium'),
      network: event.getFirstTagValue('network'),
      layer: event.getFirstTagValue('layer'),
      expiresAt: int.tryParse(event.getFirstTagValue('expiration') ?? ''),
      pubkey: event.pubkey,
    );
  }
}

/// Peer-to-peer order type.
enum OrderType {
  buy('buy'),
  sell('sell');

  final String value;
  const OrderType(this.value);

  static OrderType fromValue(String v) =>
      v == 'sell' ? OrderType.sell : OrderType.buy;
}

/// Peer-to-peer order status.
enum OrderStatus {
  pending('pending'),
  canceled('canceled'),
  inProgress('in-progress'),
  success('success'),
  expired('expired'),
  disputeOpened('dispute-opened');

  final String value;
  const OrderStatus(this.value);

  static OrderStatus fromValue(String v) => OrderStatus.values.firstWhere(
    (s) => s.value == v,
    orElse: () => OrderStatus.pending,
  );
}

/// Parsed peer-to-peer order data.
class P2POrder {
  final String identifier;
  final OrderType orderType;
  final String currency;
  final OrderStatus status;
  final int? amount;
  final String? fiatAmount;
  final List<String> paymentMethods;
  final String? premium;
  final String? network;
  final String? layer;
  final int? expiresAt;
  final String pubkey;

  const P2POrder({
    required this.identifier,
    required this.orderType,
    required this.currency,
    required this.status,
    this.amount,
    this.fiatAmount,
    this.paymentMethods = const [],
    this.premium,
    this.network,
    this.layer,
    this.expiresAt,
    required this.pubkey,
  });
}
