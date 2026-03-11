import 'package:dart_nostr/dart_nostr.dart';
import 'package:test/test.dart';

void main() {
  group('KeyPair', () {
    test('generate creates valid key pair', () {
      final kp = KeyPair.generate();
      expect(kp.privateKey.length, 64);
      expect(kp.publicKey.length, 64);
    });

    test('fromPrivateKey derives correct public key', () {
      final kp1 = KeyPair.generate();
      final kp2 = KeyPair.fromPrivateKey(kp1.privateKey);
      expect(kp2.publicKey, kp1.publicKey);
    });

    test('isValidPrivateKey validates correctly', () {
      final kp = KeyPair.generate();
      expect(KeyPair.isValidPrivateKey(kp.privateKey), isTrue);
      expect(KeyPair.isValidPrivateKey('invalid'), isFalse);
      expect(KeyPair.isValidPrivateKey('zz' * 32), isFalse);
    });
  });

  group('Event', () {
    late KeyPair keyPair;

    setUp(() {
      keyPair = KeyPair.generate();
    });

    test('sign creates valid event', () {
      final event = Event.sign(
        kind: EventKind.textNote,
        content: 'Hello Nostr!',
        privateKey: keyPair.privateKey,
      );

      expect(event.id.length, 64);
      expect(event.pubkey, keyPair.publicKey);
      expect(event.kind, 1);
      expect(event.content, 'Hello Nostr!');
      expect(event.sig.length, 128);
    });

    test('verify returns true for valid event', () {
      final event = Event.sign(
        kind: EventKind.textNote,
        content: 'Test message',
        privateKey: keyPair.privateKey,
      );

      expect(event.verify(), isTrue);
    });

    test('JSON round-trip preserves event', () {
      final original = Event.sign(
        kind: EventKind.textNote,
        content: 'Test',
        tags: [
          ['p', 'abc123'],
          ['e', 'def456'],
        ],
        privateKey: keyPair.privateKey,
      );

      final json = original.toJson();
      final restored = Event.fromJson(json);

      expect(restored.id, original.id);
      expect(restored.pubkey, original.pubkey);
      expect(restored.kind, original.kind);
      expect(restored.content, original.content);
      expect(restored.sig, original.sig);
      expect(restored.tags.length, original.tags.length);
    });

    test('event kind detection', () {
      expect(
        Event.sign(
          kind: 0,
          content: '',
          privateKey: keyPair.privateKey,
        ).isReplaceable,
        isTrue,
      );
      expect(
        Event.sign(
          kind: 1,
          content: '',
          privateKey: keyPair.privateKey,
        ).isRegular,
        isTrue,
      );
      expect(
        Event.sign(
          kind: 20000,
          content: '',
          privateKey: keyPair.privateKey,
        ).isEphemeral,
        isTrue,
      );
      expect(
        Event.sign(
          kind: 30000,
          content: '',
          privateKey: keyPair.privateKey,
        ).isAddressable,
        isTrue,
      );
    });

    test('getFirstTagValue returns correct value', () {
      final event = Event.sign(
        kind: 1,
        content: '',
        tags: [
          ['e', 'event123'],
          ['p', 'pubkey456'],
          ['d', 'identifier'],
        ],
        privateKey: keyPair.privateKey,
      );

      expect(event.getFirstTagValue('e'), 'event123');
      expect(event.getFirstTagValue('p'), 'pubkey456');
      expect(event.getFirstTagValue('d'), 'identifier');
      expect(event.getFirstTagValue('x'), isNull);
    });
  });

  group('Filter', () {
    test('serializes to correct JSON', () {
      final filter = Filter(
        kinds: [1],
        authors: ['abc123'],
        limit: 10,
        tags: {
          'e': ['event1'],
          'p': ['pubkey1'],
        },
      );

      final json = filter.toJson();
      expect(json['kinds'], [1]);
      expect(json['authors'], ['abc123']);
      expect(json['limit'], 10);
      expect(json['#e'], ['event1']);
      expect(json['#p'], ['pubkey1']);
    });

    test('deserializes from JSON', () {
      final json = {
        'kinds': [1, 7],
        'authors': ['abc'],
        '#e': ['event1'],
        'limit': 20,
      };

      final filter = Filter.fromJson(json);
      expect(filter.kinds, [1, 7]);
      expect(filter.authors, ['abc']);
      expect(filter.tags?['e'], ['event1']);
      expect(filter.limit, 20);
    });
  });

  group('NIP-19 Encoding', () {
    test('npub encode/decode round-trip', () {
      final kp = KeyPair.generate();
      final npub = Nip19.npubEncode(kp.publicKey);
      expect(npub.startsWith('npub1'), isTrue);

      final decoded = Nip19.npubDecode(npub);
      expect(decoded, kp.publicKey);
    });

    test('nsec encode/decode round-trip', () {
      final kp = KeyPair.generate();
      final nsec = Nip19.nsecEncode(kp.privateKey);
      expect(nsec.startsWith('nsec1'), isTrue);

      final decoded = Nip19.nsecDecode(nsec);
      expect(decoded, kp.privateKey);
    });

    test('note encode/decode round-trip', () {
      final kp = KeyPair.generate();
      final event = Event.sign(
        kind: 1,
        content: 'test',
        privateKey: kp.privateKey,
      );

      final note = Nip19.noteEncode(event.id);
      expect(note.startsWith('note1'), isTrue);

      final decoded = Nip19.noteDecode(note);
      expect(decoded, event.id);
    });

    test('nprofile encode/decode round-trip', () {
      final kp = KeyPair.generate();
      final encoded = Nip19.nprofileEncode(
        pubkey: kp.publicKey,
        relays: ['wss://relay.damus.io'],
      );
      expect(encoded.startsWith('nprofile1'), isTrue);

      final decoded = Nip19.nprofileDecode(encoded);
      expect(decoded.pubkey, kp.publicKey);
      expect(decoded.relays, ['wss://relay.damus.io']);
    });

    test('universal decode', () {
      final kp = KeyPair.generate();
      final npub = Nip19.npubEncode(kp.publicKey);

      final result = Nip19.decodeBech32(npub);
      expect(result, isA<Nip19Npub>());
      expect((result as Nip19Npub).pubkey, kp.publicKey);
    });
  });

  group('NIP-21 URI', () {
    test('encode and decode nostr: URI', () {
      final kp = KeyPair.generate();
      final uri = Nip21.encodeNpub(kp.publicKey);
      expect(uri.startsWith('nostr:npub1'), isTrue);

      final decoded = Nip21.decode(uri);
      expect(decoded, isA<Nip19Npub>());
    });

    test('extract URIs from text', () {
      final kp = KeyPair.generate();
      final npub = Nip19.npubEncode(kp.publicKey);
      final text = 'Check out nostr:$npub for more info';

      final uris = Nip21.extractUris(text);
      expect(uris.length, 1);
      expect(uris[0], 'nostr:$npub');
    });
  });

  group('NIP-02 Follow List', () {
    test('create and parse follow list', () {
      final kp = KeyPair.generate();
      final follows = [
        FollowEntry(
          pubkey: 'a' * 64,
          relayUrl: 'wss://relay.example.com',
          petname: 'alice',
        ),
        FollowEntry(pubkey: 'b' * 64),
      ];

      final event = Nip02.createFollowList(
        privateKey: kp.privateKey,
        follows: follows,
      );

      expect(event.kind, EventKind.followList);

      final parsed = Nip02.parseFollowList(event);
      expect(parsed.length, 2);
      expect(parsed[0].pubkey, 'a' * 64);
      expect(parsed[0].relayUrl, 'wss://relay.example.com');
      expect(parsed[0].petname, 'alice');
      expect(parsed[1].pubkey, 'b' * 64);
    });
  });

  group('NIP-25 Reactions', () {
    test('create like reaction', () {
      final kp = KeyPair.generate();
      final reaction = Nip25.like(
        privateKey: kp.privateKey,
        eventId: 'a' * 64,
        eventPubkey: 'b' * 64,
      );

      expect(reaction.kind, EventKind.reaction);
      expect(reaction.content, '+');
      expect(Nip25.isLike(reaction), isTrue);
    });
  });

  group('NIP-10 Threading', () {
    test('parse thread references with markers', () {
      final kp = KeyPair.generate();
      final reply = Event.sign(
        kind: 1,
        content: 'reply',
        tags: [
          ['e', 'root123', '', 'root'],
          ['e', 'parent456', '', 'reply'],
          ['p', 'author789'],
        ],
        privateKey: kp.privateKey,
      );

      final refs = Nip10.parseThreadReferences(reply);
      expect(refs.rootEventId, 'root123');
      expect(refs.replyToEventId, 'parent456');
      expect(refs.isReply, isTrue);
    });
  });

  group('EventKind', () {
    test('kind classification', () {
      expect(EventKind.isReplaceable(0), isTrue);
      expect(EventKind.isReplaceable(3), isTrue);
      expect(EventKind.isReplaceable(10002), isTrue);
      expect(EventKind.isEphemeral(20000), isTrue);
      expect(EventKind.isEphemeral(24133), isTrue);
      expect(EventKind.isAddressable(30023), isTrue);
      expect(EventKind.isRegular(1), isTrue);
    });
  });
}
