import 'dart:async';
import 'dart:convert';

import 'package:dart_nostr/dart_nostr.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:test/test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

void main() {
  group('ReconnectingRelay', () {
    group('basic lifecycle', () {
      late ReconnectingRelay relay;
      late StreamController<dynamic> incoming;
      late StreamController<dynamic> outgoing;

      setUp(() async {
        incoming = StreamController<dynamic>.broadcast();
        outgoing = StreamController<dynamic>.broadcast();

        relay = ReconnectingRelay(
          'wss://relay.example.com',
          channelFactory: (_) => _TestWebSocketChannel(
            incomingStream: incoming.stream,
            outgoingSink: outgoing,
          ),
        );
        await relay.connect();
      });

      tearDown(() async {
        await relay.dispose();
        await incoming.close();
        await outgoing.close();
      });

      test('isConnected is true after connect', () {
        expect(relay.isConnected, isTrue);
      });

      test('url returns the relay URL', () {
        expect(relay.url, 'wss://relay.example.com');
      });

      test('disconnect sets isConnected to false', () async {
        await relay.disconnect();
        expect(relay.isConnected, isFalse);
      });

      test('sendEvent sends correct JSON', () async {
        final keyPair = KeyPair.generate();
        final event = Event.sign(
          kind: EventKind.textNote,
          content: 'hello',
          privateKey: keyPair.privateKey,
        );

        final future = outgoing.stream.first;
        relay.sendEvent(event);
        final sent = await future;
        final decoded = jsonDecode(sent as String) as List;
        expect(decoded[0], 'EVENT');
        expect((decoded[1] as Map)['content'], 'hello');
      });

      test('subscribe sends REQ and tracks subscription', () async {
        final future = outgoing.stream.first;
        final subId = relay.subscribe([
          const Filter(kinds: [1], limit: 10),
        ]);
        expect(subId, isNotEmpty);

        final sent = await future;
        final decoded = jsonDecode(sent as String) as List;
        expect(decoded[0], 'REQ');
        expect(decoded[1], subId);
      });

      test('closeSubscription sends CLOSE', () async {
        final subId = relay.subscribe([
          const Filter(kinds: [1]),
        ]);

        final future = outgoing.stream.first;
        relay.closeSubscription(subId);
        final sent = await future;
        final decoded = jsonDecode(sent as String) as List;
        expect(decoded, ['CLOSE', subId]);
      });

      test('incoming messages are forwarded', () async {
        final keyPair = KeyPair.generate();
        final event = Event.sign(
          kind: EventKind.textNote,
          content: 'from relay',
          privateKey: keyPair.privateKey,
        );

        final future = relay.messages.first;
        incoming.add(jsonEncode(['EVENT', 'sub_1', event.toJson()]));
        final msg = await future;

        expect(msg, isA<EventMessage>());
        expect((msg as EventMessage).event.content, 'from relay');
      });

      test('raw messages are forwarded', () async {
        final future = relay.rawMessages.first;
        incoming.add(jsonEncode(['NOTICE', 'hello']));
        final raw = await future;
        expect(raw[0], 'NOTICE');
      });

      test('toString includes URL and state', () {
        expect(
          relay.toString(),
          contains('ReconnectingRelay(wss://relay.example.com'),
        );
      });
    });

    group('reconnection', () {
      test('reconnects when underlying relay disconnects', () async {
        var connectCount = 0;
        late StreamController<dynamic> incoming;
        late StreamController<dynamic> outgoing;

        incoming = StreamController<dynamic>.broadcast();
        outgoing = StreamController<dynamic>.broadcast();

        final relay = ReconnectingRelay(
          'wss://relay.example.com',
          initialDelay: const Duration(milliseconds: 10),
          maxDelay: const Duration(milliseconds: 100),
          channelFactory: (_) {
            connectCount++;
            return _TestWebSocketChannel(
              incomingStream: incoming.stream,
              outgoingSink: outgoing,
            );
          },
        );

        final reconnected = Completer<void>();
        relay.onReconnect.listen((_) {
          if (!reconnected.isCompleted) reconnected.complete();
        });

        await relay.connect();
        expect(connectCount, 1);

        // Simulate disconnect by closing the incoming stream.
        await incoming.close();

        // Re-create controllers for the reconnection.
        incoming = StreamController<dynamic>.broadcast();
        outgoing = StreamController<dynamic>.broadcast();

        await reconnected.future.timeout(const Duration(seconds: 2));
        expect(connectCount, 2);
        expect(relay.isConnected, isTrue);

        await relay.dispose();
        await incoming.close();
        await outgoing.close();
      });

      test('replays subscriptions after reconnection', () async {
        late StreamController<dynamic> incoming;
        late StreamController<dynamic> outgoing;
        final sentMessages = <String>[];

        incoming = StreamController<dynamic>.broadcast();
        outgoing = StreamController<dynamic>.broadcast();

        final relay = ReconnectingRelay(
          'wss://relay.example.com',
          initialDelay: const Duration(milliseconds: 10),
          channelFactory: (_) {
            // Reset outgoing to capture new sends.
            final channel = _TestWebSocketChannel(
              incomingStream: incoming.stream,
              outgoingSink: outgoing,
            );
            return channel;
          },
        );

        await relay.connect();

        // Subscribe before disconnect.
        outgoing.stream.listen((msg) => sentMessages.add(msg as String));
        relay.subscribe([
          const Filter(kinds: [1], limit: 5),
        ], subscriptionId: 'my_sub');

        // Wait for the REQ to be sent.
        await Future<void>.delayed(const Duration(milliseconds: 50));
        sentMessages.clear();

        final reconnected = Completer<void>();
        relay.onReconnect.listen((_) {
          if (!reconnected.isCompleted) reconnected.complete();
        });

        // Simulate disconnect.
        await incoming.close();
        incoming = StreamController<dynamic>.broadcast();
        outgoing = StreamController<dynamic>.broadcast();
        outgoing.stream.listen((msg) => sentMessages.add(msg as String));

        await reconnected.future.timeout(const Duration(seconds: 2));

        // Check that the subscription was replayed.
        await Future<void>.delayed(const Duration(milliseconds: 50));
        final replayedReq = sentMessages
            .map((s) => jsonDecode(s) as List)
            .where((l) => l[0] == 'REQ' && l[1] == 'my_sub');
        expect(replayedReq, isNotEmpty);

        await relay.dispose();
        await incoming.close();
        await outgoing.close();
      });

      test('closed subscriptions are not replayed', () async {
        late StreamController<dynamic> incoming;
        late StreamController<dynamic> outgoing;
        final sentMessages = <String>[];

        incoming = StreamController<dynamic>.broadcast();
        outgoing = StreamController<dynamic>.broadcast();

        final relay = ReconnectingRelay(
          'wss://relay.example.com',
          initialDelay: const Duration(milliseconds: 10),
          channelFactory: (_) {
            return _TestWebSocketChannel(
              incomingStream: incoming.stream,
              outgoingSink: outgoing,
            );
          },
        );

        await relay.connect();

        // Subscribe then close the subscription.
        final subId = relay.subscribe([
          const Filter(kinds: [1]),
        ], subscriptionId: 'temp_sub');
        relay.closeSubscription(subId);

        final reconnected = Completer<void>();
        relay.onReconnect.listen((_) {
          if (!reconnected.isCompleted) reconnected.complete();
        });

        // Simulate disconnect.
        await incoming.close();
        incoming = StreamController<dynamic>.broadcast();
        outgoing = StreamController<dynamic>.broadcast();
        outgoing.stream.listen((msg) => sentMessages.add(msg as String));

        await reconnected.future.timeout(const Duration(seconds: 2));
        await Future<void>.delayed(const Duration(milliseconds: 50));

        // Verify the closed subscription was NOT replayed.
        final replayed = sentMessages
            .map((s) => jsonDecode(s) as List)
            .where((l) => l[0] == 'REQ' && l[1] == 'temp_sub');
        expect(replayed, isEmpty);

        await relay.dispose();
        await incoming.close();
        await outgoing.close();
      });

      test('fires onReconnectFailed after maxRetries exceeded', () async {
        var connectCount = 0;

        final relay = ReconnectingRelay(
          'wss://relay.example.com',
          initialDelay: const Duration(milliseconds: 10),
          maxRetries: 2,
          channelFactory: (_) {
            connectCount++;
            if (connectCount > 1) {
              // Fail all reconnection attempts.
              return _FailingWebSocketChannel();
            }
            final incoming = StreamController<dynamic>.broadcast();
            final outgoing = StreamController<dynamic>.broadcast();
            // Close immediately to trigger reconnection.
            Timer(const Duration(milliseconds: 20), incoming.close);
            return _TestWebSocketChannel(
              incomingStream: incoming.stream,
              outgoingSink: outgoing,
            );
          },
        );

        final failed = Completer<Object>();
        relay.onReconnectFailed.listen((error) {
          if (!failed.isCompleted) failed.complete(error);
        });

        await relay.connect();

        final error = await failed.future.timeout(const Duration(seconds: 5));
        expect(error.toString(), contains('Max retries'));

        await relay.dispose();
      });

      test('disconnect stops reconnection', () async {
        late StreamController<dynamic> incoming;
        late StreamController<dynamic> outgoing;

        incoming = StreamController<dynamic>.broadcast();
        outgoing = StreamController<dynamic>.broadcast();

        var connectCount = 0;
        final relay = ReconnectingRelay(
          'wss://relay.example.com',
          initialDelay: const Duration(milliseconds: 50),
          channelFactory: (_) {
            connectCount++;
            return _TestWebSocketChannel(
              incomingStream: incoming.stream,
              outgoingSink: outgoing,
            );
          },
        );

        await relay.connect();
        await relay.disconnect();

        // Simulate what would be a disconnect trigger
        // (close the incoming stream after disconnect was called).
        await incoming.close();

        // Wait and verify no reconnection attempt was made.
        await Future<void>.delayed(const Duration(milliseconds: 200));
        expect(connectCount, 1);

        await incoming.close();
        await outgoing.close();
      });
    });
  });
}

/// Minimal WebSocketChannel implementation for testing.
class _TestWebSocketChannel implements WebSocketChannel {
  final Stream<dynamic> _stream;
  final _TestWebSocketSink _sink;
  final Future<void> _ready;

  _TestWebSocketChannel({
    required Stream<dynamic> incomingStream,
    required StreamController<dynamic> outgoingSink,
    Future<void>? ready,
  }) : _stream = incomingStream,
       _sink = _TestWebSocketSink(outgoingSink),
       _ready = ready ?? Future.value();

  @override
  Stream<dynamic> get stream => _stream;

  @override
  WebSocketSink get sink => _sink;

  @override
  Future<void> get ready => _ready;

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;

  @override
  void pipe(covariant StreamChannel<dynamic> other) {}

  @override
  StreamChannel<S> cast<S>() => throw UnimplementedError();

  @override
  StreamChannel<dynamic> changeSink(
    StreamSink<dynamic> Function(StreamSink<dynamic>) change,
  ) => throw UnimplementedError();

  @override
  StreamChannel<dynamic> changeStream(
    Stream<dynamic> Function(Stream<dynamic>) change,
  ) => throw UnimplementedError();

  @override
  StreamChannel<S> transform<S>(
    StreamChannelTransformer<S, dynamic> transformer,
  ) => throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _TestWebSocketSink implements WebSocketSink {
  final StreamController<dynamic> _controller;

  _TestWebSocketSink(this._controller);

  @override
  void add(dynamic data) => _controller.add(data);

  @override
  void addError(Object error, [StackTrace? stackTrace]) =>
      _controller.addError(error, stackTrace);

  @override
  Future addStream(Stream stream) => _controller.addStream(stream);

  @override
  Future close([int? closeCode, String? closeReason]) async {
    await _controller.close();
  }

  @override
  Future get done => _controller.done;
}

/// A WebSocketChannel that always fails on ready.
class _FailingWebSocketChannel implements WebSocketChannel {
  @override
  Future<void> get ready => Future.error(Exception('Connection failed'));

  @override
  Stream<dynamic> get stream => const Stream.empty();

  @override
  WebSocketSink get sink => throw UnimplementedError();

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;

  @override
  void pipe(covariant StreamChannel<dynamic> other) {}

  @override
  StreamChannel<S> cast<S>() => throw UnimplementedError();

  @override
  StreamChannel<dynamic> changeSink(
    StreamSink<dynamic> Function(StreamSink<dynamic>) change,
  ) => throw UnimplementedError();

  @override
  StreamChannel<dynamic> changeStream(
    Stream<dynamic> Function(Stream<dynamic>) change,
  ) => throw UnimplementedError();

  @override
  StreamChannel<S> transform<S>(
    StreamChannelTransformer<S, dynamic> transformer,
  ) => throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
