import 'dart:async';
import 'dart:math';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../core/event.dart';
import '../core/filter.dart';
import 'message.dart';
import 'relay.dart';

/// A relay wrapper that automatically reconnects on disconnection.
///
/// Provides the same API as [Relay] but adds automatic reconnection
/// with exponential backoff and optional subscription replay.
///
/// ```dart
/// final relay = ReconnectingRelay('wss://relay.damus.io');
/// await relay.connect();
///
/// relay.onReconnect.listen((_) => print('Reconnected!'));
///
/// relay.messages.listen((message) {
///   switch (message) {
///     case EventMessage(:final event):
///       print('Event: ${event.content}');
///     default:
///       break;
///   }
/// });
///
/// relay.subscribe([Filter(kinds: [1], limit: 10)]);
/// ```
class ReconnectingRelay {
  final String _url;
  final WebSocketChannel Function(Uri uri)? _channelFactory;

  /// The delay before the first reconnection attempt.
  final Duration initialDelay;

  /// The maximum delay between reconnection attempts.
  final Duration maxDelay;

  /// Maximum number of consecutive reconnection attempts.
  /// Set to 0 for unlimited retries.
  final int maxRetries;

  Relay _relay;
  bool _shouldReconnect = false;
  int _retryCount = 0;
  Timer? _retryTimer;
  final _random = Random();

  final _messageController = StreamController<RelayMessage>.broadcast();
  final _rawMessageController = StreamController<List<dynamic>>.broadcast();
  final _reconnectController = StreamController<void>.broadcast();
  final _reconnectFailedController = StreamController<Object>.broadcast();
  StreamSubscription? _messageSubscription;
  StreamSubscription? _rawMessageSubscription;
  StreamSubscription? _disconnectSubscription;

  /// Active subscriptions to replay after reconnection.
  /// Maps subscription ID → list of filters.
  final Map<String, List<Filter>> _activeSubscriptions = {};

  /// Creates a reconnecting relay.
  ///
  /// - [initialDelay]: Delay before the first reconnection attempt (default: 1s).
  /// - [maxDelay]: Maximum delay between attempts (default: 60s).
  /// - [maxRetries]: Max consecutive retries, 0 for unlimited (default: 0).
  ReconnectingRelay(
    String url, {
    this.initialDelay = const Duration(seconds: 1),
    this.maxDelay = const Duration(seconds: 60),
    this.maxRetries = 0,
    WebSocketChannel Function(Uri uri)? channelFactory,
  }) : _url = url,
       _channelFactory = channelFactory,
       _relay = Relay(url, channelFactory: channelFactory);

  /// The relay WebSocket URL.
  String get url => _url;

  /// Whether the relay is currently connected.
  bool get isConnected => _relay.isConnected;

  /// Stream of parsed relay messages.
  Stream<RelayMessage> get messages => _messageController.stream;

  /// Stream of raw JSON-decoded messages.
  Stream<List<dynamic>> get rawMessages => _rawMessageController.stream;

  /// Fires after a successful reconnection.
  Stream<void> get onReconnect => _reconnectController.stream;

  /// Fires when max retries exceeded or reconnection permanently fails.
  Stream<Object> get onReconnectFailed => _reconnectFailedController.stream;

  /// Connect to the relay and enable automatic reconnection.
  Future<void> connect({Duration timeout = const Duration(seconds: 10)}) async {
    _shouldReconnect = true;
    _retryCount = 0;
    await _relay.connect(timeout: timeout);
    _listenToRelay();
  }

  /// Disconnect and stop automatic reconnection.
  Future<void> disconnect() async {
    _shouldReconnect = false;
    _retryTimer?.cancel();
    _retryTimer = null;
    await _messageSubscription?.cancel();
    await _rawMessageSubscription?.cancel();
    await _disconnectSubscription?.cancel();
    _messageSubscription = null;
    _rawMessageSubscription = null;
    _disconnectSubscription = null;
    await _relay.disconnect();
  }

  /// Send a signed event to the relay.
  void sendEvent(Event event) => _relay.sendEvent(event);

  /// Subscribe to events matching the given filters.
  ///
  /// Subscriptions are tracked and replayed after reconnection.
  String subscribe(List<Filter> filters, {String? subscriptionId}) {
    final subId = _relay.subscribe(filters, subscriptionId: subscriptionId);
    _activeSubscriptions[subId] = filters;
    return subId;
  }

  /// Close a subscription.
  void closeSubscription(String subscriptionId) {
    _activeSubscriptions.remove(subscriptionId);
    if (_relay.isConnected) {
      _relay.closeSubscription(subscriptionId);
    }
  }

  /// Send an AUTH event to the relay.
  void sendAuth(Event authEvent) => _relay.sendAuth(authEvent);

  /// Request a count of events matching filters.
  String count(List<Filter> filters, {String? subscriptionId}) {
    return _relay.count(filters, subscriptionId: subscriptionId);
  }

  /// Send a raw message.
  void sendRaw(String message) => _relay.sendRaw(message);

  void _listenToRelay() {
    _messageSubscription?.cancel();
    _rawMessageSubscription?.cancel();
    _disconnectSubscription?.cancel();

    _messageSubscription = _relay.messages.listen(
      (msg) => _messageController.add(msg),
      onError: (e) => _messageController.addError(e),
    );

    _rawMessageSubscription = _relay.rawMessages.listen(
      (msg) => _rawMessageController.add(msg),
    );

    _disconnectSubscription = _relay.onDisconnected.listen(
      (_) => _onDisconnected(),
    );
  }

  void _onDisconnected() {
    if (!_shouldReconnect) return;
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (maxRetries > 0 && _retryCount >= maxRetries) {
      _reconnectFailedController.add(
        'Max retries ($maxRetries) exceeded for $url',
      );
      return;
    }

    final delayMs = initialDelay.inMilliseconds * pow(2, _retryCount);
    final cappedMs = min(delayMs, maxDelay.inMilliseconds);
    final jitterMs = _random.nextInt(500);
    final delay = Duration(milliseconds: cappedMs.toInt() + jitterMs);

    _retryCount++;
    _retryTimer = Timer(delay, _attemptReconnect);
  }

  Future<void> _attemptReconnect() async {
    if (!_shouldReconnect) return;

    try {
      // Create a fresh relay instance for the new connection.
      _relay = Relay(_url, channelFactory: _channelFactory);
      await _relay.connect();
      _retryCount = 0;
      _listenToRelay();
      _replaySubscriptions();
      _reconnectController.add(null);
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _replaySubscriptions() {
    for (final entry in _activeSubscriptions.entries) {
      _relay.subscribe(entry.value, subscriptionId: entry.key);
    }
  }

  /// Dispose of all resources.
  Future<void> dispose() async {
    await disconnect();
    await _messageController.close();
    await _rawMessageController.close();
    await _reconnectController.close();
    await _reconnectFailedController.close();
  }

  @override
  String toString() => 'ReconnectingRelay($url, connected: $isConnected)';
}
