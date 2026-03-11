import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../core/exceptions.dart';
import '../core/event.dart';
import '../core/filter.dart';
import 'message.dart';

/// A connection to a single Nostr relay via WebSocket.
///
/// Handles the NIP-01 protocol: sending events, subscribing with filters,
/// and receiving relay messages.
///
/// ```dart
/// final relay = Relay('wss://relay.damus.io');
/// await relay.connect();
///
/// relay.messages.listen((message) {
///   switch (message) {
///     case EventMessage(:final event):
///       print('Event: ${event.content}');
///     case EoseMessage():
///       print('End of stored events');
///     default:
///       break;
///   }
/// });
///
/// relay.subscribe([Filter(kinds: [1], limit: 10)]);
/// ```
class Relay {
  /// The relay WebSocket URL (e.g., wss://relay.damus.io).
  final String url;

  final WebSocketChannel Function(Uri uri) _channelFactory;
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  final _messageController = StreamController<RelayMessage>.broadcast();
  final _rawMessageController = StreamController<List<dynamic>>.broadcast();
  final _disconnectedController = StreamController<void>.broadcast();
  int _subscriptionCounter = 0;

  /// Creates a relay connection to the given [url].
  ///
  /// The optional [channelFactory] allows injecting a custom WebSocket
  /// channel constructor (useful for testing).
  Relay(this.url, {WebSocketChannel Function(Uri uri)? channelFactory})
    : _channelFactory = channelFactory ?? WebSocketChannel.connect;

  /// Whether the relay is currently connected.
  bool get isConnected => _channel != null;

  /// Stream of parsed relay messages.
  Stream<RelayMessage> get messages => _messageController.stream;

  /// Stream of raw JSON-decoded messages (for custom handling).
  Stream<List<dynamic>> get rawMessages => _rawMessageController.stream;

  /// Fires when the WebSocket connection is closed (by server or client).
  Stream<void> get onDisconnected => _disconnectedController.stream;

  /// Connect to the relay.
  ///
  /// The [timeout] parameter controls how long to wait for the WebSocket
  /// connection to be established before throwing a [RelayConnectionException].
  Future<void> connect({Duration timeout = const Duration(seconds: 10)}) async {
    if (isConnected) return;

    final uri = Uri.parse(url);
    _channel = _channelFactory(uri);
    try {
      await _channel!.ready.timeout(timeout);
    } on TimeoutException {
      _channel = null;
      throw RelayConnectionException(
        'Connection to $url timed out',
        relayUrl: url,
      );
    } catch (e) {
      _channel = null;
      rethrow;
    }

    _subscription = _channel!.stream.listen(
      (data) {
        try {
          final decoded = jsonDecode(data as String) as List<dynamic>;
          _rawMessageController.add(decoded);
          final message = RelayMessage.parse(decoded);
          _messageController.add(message);
        } catch (e) {
          _messageController.addError(e);
        }
      },
      onError: (error) {
        _messageController.addError(error);
      },
      onDone: () {
        _cleanup();
      },
    );
  }

  /// Disconnect from the relay.
  Future<void> disconnect() async {
    await _subscription?.cancel();
    await _channel?.sink.close();
    _cleanup();
  }

  /// Send a signed event to the relay (NIP-01 EVENT message).
  void sendEvent(Event event) {
    _ensureConnected();
    _send(jsonEncode(['EVENT', event.toJson()]));
  }

  /// Subscribe to events matching the given filters (NIP-01 REQ message).
  ///
  /// Returns the subscription ID used. If [subscriptionId] is not provided,
  /// one is generated automatically.
  String subscribe(List<Filter> filters, {String? subscriptionId}) {
    _ensureConnected();
    final subId = subscriptionId ?? _generateSubscriptionId();
    final message = ['REQ', subId, ...filters.map((f) => f.toJson())];
    _send(jsonEncode(message));
    return subId;
  }

  /// Close a subscription (NIP-01 CLOSE message).
  void closeSubscription(String subscriptionId) {
    _ensureConnected();
    _send(jsonEncode(['CLOSE', subscriptionId]));
  }

  /// Send an AUTH event to the relay (NIP-42).
  void sendAuth(Event authEvent) {
    _ensureConnected();
    _send(jsonEncode(['AUTH', authEvent.toJson()]));
  }

  /// Request a count of events matching filters (NIP-45).
  String count(List<Filter> filters, {String? subscriptionId}) {
    _ensureConnected();
    final subId = subscriptionId ?? _generateSubscriptionId();
    final message = ['COUNT', subId, ...filters.map((f) => f.toJson())];
    _send(jsonEncode(message));
    return subId;
  }

  /// Send a raw JSON-encoded message to the relay.
  void sendRaw(String message) {
    _ensureConnected();
    _send(message);
  }

  void _send(String data) {
    _channel?.sink.add(data);
  }

  void _ensureConnected() {
    if (!isConnected) {
      throw StateError('Not connected to relay: $url');
    }
  }

  String _generateSubscriptionId() {
    _subscriptionCounter++;
    return 'sub_$_subscriptionCounter';
  }

  void _cleanup() {
    final wasConnected = _channel != null;
    _channel = null;
    _subscription = null;
    if (wasConnected) {
      _disconnectedController.add(null);
    }
  }

  /// Dispose of all resources. Call when the relay is no longer needed.
  Future<void> dispose() async {
    await disconnect();
    await _messageController.close();
    await _rawMessageController.close();
    await _disconnectedController.close();
  }

  @override
  String toString() => 'Relay($url, connected: $isConnected)';
}
