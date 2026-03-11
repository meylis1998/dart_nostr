import 'package:nostr_nips/nostr_nips.dart';
import 'package:test/test.dart';

void main() {
  group('RelayMessage parsing', () {
    test('parse EVENT message', () {
      final kp = KeyPair.generate();
      final event = Event.sign(
        kind: 1,
        content: 'test',
        privateKey: kp.privateKey,
      );
      final msg = RelayMessage.parse(['EVENT', 'sub1', event.toJson()]);

      expect(msg, isA<EventMessage>());
      final em = msg as EventMessage;
      expect(em.subscriptionId, 'sub1');
      expect(em.event.id, event.id);
    });

    test('parse OK message (accepted)', () {
      final msg = RelayMessage.parse(['OK', 'abc123', true, '']);
      expect(msg, isA<OkMessage>());
      final ok = msg as OkMessage;
      expect(ok.eventId, 'abc123');
      expect(ok.accepted, isTrue);
      expect(ok.message, '');
      expect(ok.reason, isNull);
    });

    test('parse OK message (rejected with reason)', () {
      final msg = RelayMessage.parse(['OK', 'abc', false, 'blocked: spam']);
      final ok = msg as OkMessage;
      expect(ok.accepted, isFalse);
      expect(ok.reason, 'blocked');
    });

    test('parse OK message (rejected: duplicate)', () {
      final msg = RelayMessage.parse([
        'OK',
        'abc',
        false,
        'duplicate: already have',
      ]);
      expect((msg as OkMessage).reason, 'duplicate');
    });

    test('parse OK message (rejected: rate-limited)', () {
      final msg = RelayMessage.parse([
        'OK',
        'abc',
        false,
        'rate-limited: slow down',
      ]);
      expect((msg as OkMessage).reason, 'rate-limited');
    });

    test('parse EOSE message', () {
      final msg = RelayMessage.parse(['EOSE', 'sub1']);
      expect(msg, isA<EoseMessage>());
      expect((msg as EoseMessage).subscriptionId, 'sub1');
    });

    test('parse CLOSED message', () {
      final msg = RelayMessage.parse([
        'CLOSED',
        'sub1',
        'error: too many subscriptions',
      ]);
      expect(msg, isA<ClosedMessage>());
      final cm = msg as ClosedMessage;
      expect(cm.subscriptionId, 'sub1');
      expect(cm.message, 'error: too many subscriptions');
    });

    test('parse NOTICE message', () {
      final msg = RelayMessage.parse(['NOTICE', 'rate limited']);
      expect(msg, isA<NoticeMessage>());
      expect((msg as NoticeMessage).message, 'rate limited');
    });

    test('parse AUTH message', () {
      final msg = RelayMessage.parse(['AUTH', 'challenge123']);
      expect(msg, isA<AuthMessage>());
      expect((msg as AuthMessage).challenge, 'challenge123');
    });

    test('parse COUNT message', () {
      final msg = RelayMessage.parse([
        'COUNT',
        'sub1',
        {'count': 42},
      ]);
      expect(msg, isA<CountMessage>());
      final cm = msg as CountMessage;
      expect(cm.subscriptionId, 'sub1');
      expect(cm.count, 42);
    });

    test('parse COUNT message with approximate flag', () {
      final msg = RelayMessage.parse([
        'COUNT',
        'sub1',
        {'count': 100, 'approximate': true},
      ]);
      final cm = msg as CountMessage;
      expect(cm.count, 100);
      expect(cm.approximate, isTrue);
    });

    test('parse NEG-MSG message', () {
      final msg = RelayMessage.parse(['NEG-MSG', 'sub1', 'deadbeef']);
      expect(msg, isA<NegMsgMessage>());
      final nm = msg as NegMsgMessage;
      expect(nm.subscriptionId, 'sub1');
      expect(nm.message, 'deadbeef');
    });

    test('parse NEG-ERR message', () {
      final msg = RelayMessage.parse(['NEG-ERR', 'sub1', 'RESULTS_TOO_BIG']);
      expect(msg, isA<NegErrMessage>());
      final ne = msg as NegErrMessage;
      expect(ne.subscriptionId, 'sub1');
      expect(ne.reason, 'RESULTS_TOO_BIG');
    });

    test('parse unknown message type', () {
      final msg = RelayMessage.parse(['UNKNOWN', 'data']);
      expect(msg, isA<UnknownMessage>());
      expect((msg as UnknownMessage).type, 'UNKNOWN');
    });

    test('throws on empty message', () {
      expect(() => RelayMessage.parse([]), throwsFormatException);
    });

    test('throws on invalid EVENT (missing fields)', () {
      expect(() => RelayMessage.parse(['EVENT']), throwsFormatException);
    });

    test('throws on invalid OK (missing fields)', () {
      expect(() => RelayMessage.parse(['OK', 'abc']), throwsFormatException);
    });

    test('pattern matching works on all types', () {
      final kp = KeyPair.generate();
      final event = Event.sign(
        kind: 1,
        content: 'test',
        privateKey: kp.privateKey,
      );

      final messages = [
        RelayMessage.parse(['EVENT', 'sub1', event.toJson()]),
        RelayMessage.parse(['OK', 'abc', true, '']),
        RelayMessage.parse(['EOSE', 'sub1']),
        RelayMessage.parse(['CLOSED', 'sub1', 'done']),
        RelayMessage.parse(['NOTICE', 'hi']),
        RelayMessage.parse(['AUTH', 'challenge']),
        RelayMessage.parse([
          'COUNT',
          'sub1',
          {'count': 1},
        ]),
        RelayMessage.parse(['NEG-MSG', 'sub1', 'ab']),
        RelayMessage.parse(['NEG-ERR', 'sub1', 'err']),
        RelayMessage.parse(['CUSTOM', 'data']),
      ];

      var matched = 0;
      for (final msg in messages) {
        switch (msg) {
          case EventMessage():
          case OkMessage():
          case EoseMessage():
          case ClosedMessage():
          case NoticeMessage():
          case AuthMessage():
          case CountMessage():
          case NegMsgMessage():
          case NegErrMessage():
          case UnknownMessage():
            matched++;
        }
      }
      expect(matched, 10);
    });
  });
}
