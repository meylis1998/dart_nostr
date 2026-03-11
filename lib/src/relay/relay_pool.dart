import 'dart:async';

import '../core/event.dart';
import '../core/filter.dart';
import 'message.dart';
import 'relay.dart';

/// Manages connections to multiple Nostr relays simultaneously.
///
/// Broadcasts events and subscriptions to all connected relays,
/// and provides a unified stream of all relay messages.
///
/// ```dart
/// final pool = RelayPool([
///   'wss://relay.damus.io',
///   'wss://nos.lol',
///   'wss://relay.nostr.band',
/// ]);
///
/// await pool.connectAll();
///
/// pool.messages.listen((msg) {
///   switch (msg.message) {
///     case EventMessage(:final event):
///       print('From ${msg.relayUrl}: ${event.content}');
///     default:
///       break;
///   }
/// });
///
/// pool.subscribe([Filter(kinds: [1], limit: 20)]);
/// ```
class RelayPool {
  final Map<String, Relay> _relays = {};
  final _messageController = StreamController<RelayPoolMessage>.broadcast();
  final Map<String, StreamSubscription> _subscriptions = {};

  /// Create a relay pool with the given relay URLs.
  RelayPool([List<String> urls = const []]) {
    for (final url in urls) {
      addRelay(url);
    }
  }

  /// All relay URLs in the pool.
  Set<String> get urls => _relays.keys.toSet();

  /// All relay instances in the pool.
  Iterable<Relay> get relays => _relays.values;

  /// Get a specific relay by URL.
  Relay? getRelay(String url) => _relays[url];

  /// Unified stream of messages from all relays, tagged with relay URL.
  Stream<RelayPoolMessage> get messages => _messageController.stream;

  /// Add a relay to the pool.
  void addRelay(String url) {
    if (_relays.containsKey(url)) return;
    _relays[url] = Relay(url);
  }

  /// Remove a relay from the pool and disconnect it.
  Future<void> removeRelay(String url) async {
    final relay = _relays.remove(url);
    if (relay != null) {
      await _subscriptions[url]?.cancel();
      _subscriptions.remove(url);
      await relay.dispose();
    }
  }

  /// Connect to all relays in the pool.
  Future<ConnectAllResult> connectAll() async {
    final connected = <String>[];
    final failed = <String, Object>{};

    await Future.wait(
      _relays.entries.map((entry) async {
        try {
          await entry.value.connect();
          _listenToRelay(entry.key, entry.value);
          connected.add(entry.key);
        } catch (e) {
          failed[entry.key] = e;
          _messageController.addError(
            RelayPoolError(relayUrl: entry.key, error: e),
          );
        }
      }),
    );

    return ConnectAllResult(connected: connected, failed: failed);
  }

  /// Connect to a specific relay in the pool.
  Future<void> connectRelay(String url) async {
    final relay = _relays[url];
    if (relay == null) throw StateError('Relay not in pool: $url');
    await relay.connect();
    _listenToRelay(url, relay);
  }

  /// Disconnect from all relays.
  Future<void> disconnectAll() async {
    for (final sub in _subscriptions.values) {
      await sub.cancel();
    }
    _subscriptions.clear();
    await Future.wait(_relays.values.map((r) => r.disconnect()));
  }

  /// Send an event to all connected relays.
  void sendEvent(Event event) {
    for (final relay in _relays.values) {
      if (relay.isConnected) {
        relay.sendEvent(event);
      }
    }
  }

  /// Send an event to specific relays.
  void sendEventTo(Event event, List<String> relayUrls) {
    for (final url in relayUrls) {
      final relay = _relays[url];
      if (relay != null && relay.isConnected) {
        relay.sendEvent(event);
      }
    }
  }

  /// Subscribe to events on all connected relays.
  ///
  /// Returns the subscription ID used.
  String subscribe(List<Filter> filters, {String? subscriptionId}) {
    String? subId;
    for (final relay in _relays.values) {
      if (relay.isConnected) {
        subId = relay.subscribe(
          filters,
          subscriptionId: subscriptionId ?? subId,
        );
        subscriptionId ??= subId;
      }
    }
    return subId ?? subscriptionId ?? 'sub_pool';
  }

  /// Close a subscription on all relays.
  void closeSubscription(String subscriptionId) {
    for (final relay in _relays.values) {
      if (relay.isConnected) {
        relay.closeSubscription(subscriptionId);
      }
    }
  }

  /// Request a count on all connected relays (NIP-45).
  String count(List<Filter> filters, {String? subscriptionId}) {
    String? subId;
    for (final relay in _relays.values) {
      if (relay.isConnected) {
        subId = relay.count(filters, subscriptionId: subscriptionId ?? subId);
        subscriptionId ??= subId;
      }
    }
    return subId ?? subscriptionId ?? 'count_pool';
  }

  Future<void> _listenToRelay(String url, Relay relay) async {
    await _subscriptions[url]?.cancel();
    _subscriptions[url] = relay.messages.listen(
      (message) {
        _messageController.add(
          RelayPoolMessage(relayUrl: url, message: message),
        );
      },
      onError: (error) {
        _messageController.addError(
          RelayPoolError(relayUrl: url, error: error),
        );
      },
    );
  }

  /// Dispose of all resources.
  Future<void> dispose() async {
    await disconnectAll();
    for (final relay in _relays.values) {
      await relay.dispose();
    }
    _relays.clear();
    await _messageController.close();
  }
}

/// A message from the relay pool, tagged with the originating relay URL.
class RelayPoolMessage {
  final String relayUrl;
  final RelayMessage message;

  const RelayPoolMessage({required this.relayUrl, required this.message});

  @override
  String toString() => 'RelayPoolMessage(relay: $relayUrl, message: $message)';
}

/// Result of connecting to all relays in the pool.
class ConnectAllResult {
  /// URLs of relays that connected successfully.
  final List<String> connected;

  /// Map of relay URLs to errors for relays that failed to connect.
  final Map<String, Object> failed;

  const ConnectAllResult({required this.connected, required this.failed});

  /// Whether all relays connected successfully.
  bool get allSucceeded => failed.isEmpty;

  /// Whether all relays failed to connect.
  bool get allFailed => connected.isEmpty;
}

/// An error from a specific relay in the pool.
class RelayPoolError {
  final String relayUrl;
  final Object error;

  const RelayPoolError({required this.relayUrl, required this.error});

  @override
  String toString() => 'RelayPoolError(relay: $relayUrl, error: $error)';
}
