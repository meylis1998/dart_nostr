import 'dart:async';
import 'dart:convert';

import 'package:nostr_nips/nostr_nips.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:test/test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

void main() {
  group('Relay', () {
    group('not connected', () {
      test('isConnected is false initially', () {
        final relay = Relay('wss://relay.example.com');
        expect(relay.isConnected, isFalse);
      });

      test('sendEvent throws StateError when not connected', () {
        final relay = Relay('wss://relay.example.com');
        final event = Event.sign(
          kind: EventKind.textNote,
          content: 'test',
          privateKey: KeyPair.generate().privateKey,
        );
        expect(() => relay.sendEvent(event), throwsStateError);
      });

      test('subscribe throws StateError when not connected', () {
        final relay = Relay('wss://relay.example.com');
        expect(
          () => relay.subscribe([
            const Filter(kinds: [1]),
          ]),
          throwsStateError,
        );
      });

      test('closeSubscription throws StateError when not connected', () {
        final relay = Relay('wss://relay.example.com');
        expect(() => relay.closeSubscription('sub_1'), throwsStateError);
      });

      test('sendAuth throws StateError when not connected', () {
        final relay = Relay('wss://relay.example.com');
        final event = Event.sign(
          kind: EventKind.clientAuth,
          content: '',
          privateKey: KeyPair.generate().privateKey,
        );
        expect(() => relay.sendAuth(event), throwsStateError);
      });

      test('count throws StateError when not connected', () {
        final relay = Relay('wss://relay.example.com');
        expect(
          () => relay.count([
            const Filter(kinds: [1]),
          ]),
          throwsStateError,
        );
      });

      test('sendRaw throws StateError when not connected', () {
        final relay = Relay('wss://relay.example.com');
        expect(() => relay.sendRaw('["EVENT"]'), throwsStateError);
      });

      test('disconnect when not connected does not throw', () async {
        final relay = Relay('wss://relay.example.com');
        await relay.disconnect();
        expect(relay.isConnected, isFalse);
      });
    });

    group('connected via channelFactory', () {
      late Relay relay;
      late StreamController<dynamic> incoming;
      late StreamController<dynamic> outgoing;

      setUp(() async {
        incoming = StreamController<dynamic>.broadcast();
        outgoing = StreamController<dynamic>.broadcast();

        relay = Relay(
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

      test('connect when already connected is a no-op', () async {
        await relay.connect();
        expect(relay.isConnected, isTrue);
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
        expect(decoded[1], isA<Map<String, dynamic>>());
        expect((decoded[1] as Map)['content'], 'hello');
      });

      test(
        'subscribe sends REQ with filters and returns subscription ID',
        () async {
          final future = outgoing.stream.first;
          final subId = relay.subscribe([
            const Filter(kinds: [1], limit: 10),
          ]);
          expect(subId, startsWith('sub_'));

          final sent = await future;
          final decoded = jsonDecode(sent as String) as List;
          expect(decoded[0], 'REQ');
          expect(decoded[1], subId);
          expect((decoded[2] as Map)['kinds'], [1]);
        },
      );

      test('subscribe uses custom subscription ID when provided', () async {
        final future = outgoing.stream.first;
        final subId = relay.subscribe([
          const Filter(kinds: [1]),
        ], subscriptionId: 'my_sub');
        expect(subId, 'my_sub');

        final sent = await future;
        final decoded = jsonDecode(sent as String) as List;
        expect(decoded[1], 'my_sub');
      });

      test('subscription IDs are monotonically increasing', () {
        final id1 = relay.subscribe([
          const Filter(kinds: [1]),
        ]);
        final id2 = relay.subscribe([
          const Filter(kinds: [1]),
        ]);
        expect(id1, 'sub_1');
        expect(id2, 'sub_2');
      });

      test('closeSubscription sends CLOSE message', () async {
        final future = outgoing.stream.first;
        relay.closeSubscription('sub_1');
        final sent = await future;
        final decoded = jsonDecode(sent as String) as List;
        expect(decoded, ['CLOSE', 'sub_1']);
      });

      test('count sends COUNT message', () async {
        final future = outgoing.stream.first;
        final subId = relay.count([
          const Filter(kinds: [1]),
        ]);
        final sent = await future;
        final decoded = jsonDecode(sent as String) as List;
        expect(decoded[0], 'COUNT');
        expect(decoded[1], subId);
      });

      test('sendAuth sends AUTH message', () async {
        final keyPair = KeyPair.generate();
        final event = Event.sign(
          kind: EventKind.clientAuth,
          content: '',
          privateKey: keyPair.privateKey,
        );

        final future = outgoing.stream.first;
        relay.sendAuth(event);
        final sent = await future;
        final decoded = jsonDecode(sent as String) as List;
        expect(decoded[0], 'AUTH');
      });

      test('incoming EVENT message is parsed and emitted', () async {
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
        final eventMsg = msg as EventMessage;
        expect(eventMsg.subscriptionId, 'sub_1');
        expect(eventMsg.event.content, 'from relay');
      });

      test('incoming EOSE message is parsed', () async {
        final future = relay.messages.first;
        incoming.add(jsonEncode(['EOSE', 'sub_1']));
        final msg = await future;

        expect(msg, isA<EoseMessage>());
        expect((msg as EoseMessage).subscriptionId, 'sub_1');
      });

      test('incoming OK message is parsed', () async {
        final future = relay.messages.first;
        incoming.add(jsonEncode(['OK', 'abc123', true, '']));
        final msg = await future;

        expect(msg, isA<OkMessage>());
        final ok = msg as OkMessage;
        expect(ok.eventId, 'abc123');
        expect(ok.accepted, isTrue);
      });

      test('raw messages are emitted on rawMessages stream', () async {
        final future = relay.rawMessages.first;
        incoming.add(jsonEncode(['NOTICE', 'hello']));
        final raw = await future;

        expect(raw[0], 'NOTICE');
        expect(raw[1], 'hello');
      });

      test('malformed JSON emits error on messages stream', () async {
        final completer = Completer<Object>();
        relay.messages.listen((_) {}, onError: (e) => completer.complete(e));
        incoming.add('not valid json{{{');
        final error = await completer.future;
        expect(error, isA<FormatException>());
      });
    });

    group('toString', () {
      test('shows URL and connection state', () {
        final relay = Relay('wss://relay.example.com');
        expect(
          relay.toString(),
          'Relay(wss://relay.example.com, connected: false)',
        );
      });
    });
  });

  group('RelayPool', () {
    group('pool management', () {
      test('addRelay adds to pool', () {
        final pool = RelayPool();
        pool.addRelay('wss://relay1.example.com');
        expect(pool.urls, contains('wss://relay1.example.com'));
      });

      test('duplicate addRelay is a no-op', () {
        final pool = RelayPool();
        pool.addRelay('wss://relay1.example.com');
        pool.addRelay('wss://relay1.example.com');
        expect(pool.urls.length, 1);
      });

      test('constructor accepts URL list', () {
        final pool = RelayPool([
          'wss://relay1.example.com',
          'wss://relay2.example.com',
        ]);
        expect(pool.urls.length, 2);
      });

      test('getRelay returns relay or null', () {
        final pool = RelayPool(['wss://relay1.example.com']);
        expect(pool.getRelay('wss://relay1.example.com'), isNotNull);
        expect(pool.getRelay('wss://unknown.com'), isNull);
      });

      test('removeRelay removes from pool', () async {
        final pool = RelayPool(['wss://relay1.example.com']);
        await pool.removeRelay('wss://relay1.example.com');
        expect(pool.urls, isEmpty);
      });

      test('removeRelay for non-existent URL does nothing', () async {
        final pool = RelayPool();
        await pool.removeRelay('wss://nonexistent.com');
        expect(pool.urls, isEmpty);
      });
    });

    group('not connected operations', () {
      test('connectRelay throws StateError for unknown URL', () {
        final pool = RelayPool();
        expect(() => pool.connectRelay('wss://unknown.com'), throwsStateError);
      });

      test('subscribe returns fallback ID when no relays connected', () {
        final pool = RelayPool(['wss://relay.example.com']);
        final subId = pool.subscribe([
          const Filter(kinds: [1]),
        ]);
        expect(subId, 'sub_pool');
      });

      test('sendEvent skips disconnected relays without error', () {
        final pool = RelayPool(['wss://relay.example.com']);
        final event = Event.sign(
          kind: EventKind.textNote,
          content: 'test',
          privateKey: KeyPair.generate().privateKey,
        );
        pool.sendEvent(event);
      });

      test('closeSubscription on disconnected relays does not throw', () {
        final pool = RelayPool(['wss://relay.example.com']);
        pool.closeSubscription('sub_1');
      });
    });
  });
}

/// Minimal WebSocketChannel implementation for testing.
///
/// Uses a [StreamController] for incoming data (server→client) and
/// a separate [StreamController] as the outgoing sink (client→server).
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
