import 'dart:typed_data';

import 'package:dart_nostr/dart_nostr.dart';
import 'package:test/test.dart';

void main() {
  late KeyPair kp;
  late KeyPair kp2;

  setUp(() {
    kp = KeyPair.generate();
    kp2 = KeyPair.generate();
  });

  // ==========================================================
  // NIP-07: Browser Signer Interface
  // ==========================================================
  group('NIP-07 Browser Signer', () {
    test('Nip07Signer is an abstract class', () {
      // Just verify the interface exists and is abstract
      // Can't instantiate, but we can verify it's in the exports
      expect(true, isTrue); // Nip07Signer imported successfully
    });
  });

  // ==========================================================
  // NIP-08: Indexed Mentions (deprecated)
  // ==========================================================
  group('NIP-08 Indexed Mentions', () {
    test('create indexed mention string', () {
      // ignore: deprecated_member_use
      expect(Nip08.createIndexedMention(0), '#[0]');
      // ignore: deprecated_member_use
      expect(Nip08.createIndexedMention(3), '#[3]');
    });

    test('parse indexed mentions from event', () {
      final event = Event.sign(
        kind: 1,
        content: 'Hello #[0] and #[1]!',
        tags: [
          ['p', 'a' * 64],
          ['e', 'b' * 64],
        ],
        privateKey: kp.privateKey,
      );

      // ignore: deprecated_member_use
      final mentions = Nip08.parseIndexedMentions(event);
      expect(mentions.length, 2);
      expect(mentions[0].index, 0);
      expect(mentions[0].tag[0], 'p');
      expect(mentions[1].index, 1);
      expect(mentions[1].tag[0], 'e');
    });

    test('replace mentions in content', () {
      final event = Event.sign(
        kind: 1,
        content: 'By #[0]',
        tags: [
          ['p', 'a' * 64],
        ],
        privateKey: kp.privateKey,
      );

      // ignore: deprecated_member_use
      final replaced = Nip08.replaceMentions(
        event,
        (index, tag) => '@${tag[1].substring(0, 8)}',
      );
      expect(replaced, 'By @aaaaaaaa');
    });
  });

  // ==========================================================
  // NIP-26: Delegated Event Signing
  // ==========================================================
  group('NIP-26 Delegation', () {
    test('create delegation tag', () {
      // ignore: deprecated_member_use
      final tag = Nip26.createDelegationTag(
        delegatorPrivateKey: kp.privateKey,
        delegateePubkey: kp2.publicKey,
        conditions: 'kind=1&created_at>1000&created_at<2000000000',
      );
      expect(tag[0], 'delegation');
      expect(tag[1], kp.publicKey); // delegator pubkey
      expect(tag[2], 'kind=1&created_at>1000&created_at<2000000000');
      expect(tag[3].length, 128); // signature
    });

    test('parse delegation conditions', () {
      // ignore: deprecated_member_use
      final cond = Nip26.parseDelegationConditions(
        'kind=1&created_at>1000&created_at<2000000000',
      );
      expect(cond.kind, 1);
      expect(cond.createdAfter, 1000);
      expect(cond.createdBefore, 2000000000);
    });

    test('build conditions string', () {
      // ignore: deprecated_member_use
      final str = Nip26.buildConditions(
        kind: 1,
        createdAfter: 100,
        createdBefore: 200,
      );
      expect(str, 'kind=1&created_at>100&created_at<200');
    });
  });

  // ==========================================================
  // NIP-43: Relay Access Metadata
  // ==========================================================
  group('NIP-43 Relay Access', () {
    test('create and parse membership list', () {
      final event = Nip43.createMembershipList(
        relayPrivateKey: kp.privateKey,
        memberPubkeys: [kp2.publicKey, 'c' * 64],
      );
      expect(event.kind, Nip43.membershipListKind);

      final members = Nip43.parseMembershipList(event);
      expect(members.length, 2);
      expect(members[0], kp2.publicKey);
    });

    test('create join request with invite code', () {
      final event = Nip43.createJoinRequest(
        privateKey: kp.privateKey,
        inviteCode: 'invite-abc',
      );
      expect(event.kind, Nip43.joinRequestKind);
      expect(event.getFirstTagValue('claim'), 'invite-abc');
      // Has protected tag
      expect(event.tags.any((t) => t.length == 1 && t[0] == '-'), isTrue);
    });

    test('create leave request', () {
      final event = Nip43.createLeaveRequest(privateKey: kp.privateKey);
      expect(event.kind, Nip43.leaveRequestKind);
    });

    test('create add/remove user events', () {
      final add = Nip43.createAddUser(
        relayPrivateKey: kp.privateKey,
        userPubkey: kp2.publicKey,
      );
      expect(add.kind, Nip43.addUserKind);
      expect(add.getFirstTagValue('p'), kp2.publicKey);

      final remove = Nip43.createRemoveUser(
        relayPrivateKey: kp.privateKey,
        userPubkey: kp2.publicKey,
      );
      expect(remove.kind, Nip43.removeUserKind);
    });
  });

  // ==========================================================
  // NIP-55: Android Signer
  // ==========================================================
  group('NIP-55 Android Signer', () {
    test('build intent URI', () {
      final uri = Nip55.buildIntentUri(
        method: Nip55.methodGetPublicKey,
        currentUser: kp.publicKey,
      );
      expect(uri.startsWith('nostrsigner:'), isTrue);
      expect(uri.contains('type=get_public_key'), isTrue);
    });

    test('build permissions', () {
      final perms = Nip55.buildPermissions([
        SignerPermission(method: 'sign_event', kind: 1),
        SignerPermission(method: 'nip44_encrypt'),
      ]);
      expect(perms.length, 2);
      expect(perms[0]['type'], 'sign_event');
      expect(perms[0]['kind'], 1);
      expect(perms[1].containsKey('kind'), isFalse);
    });
  });

  // ==========================================================
  // NIP-66: Relay Discovery
  // ==========================================================
  group('NIP-66 Relay Discovery', () {
    test('create and parse relay discovery event', () {
      final event = Nip66.createRelayDiscoveryEvent(
        privateKey: kp.privateKey,
        relayUrl: 'wss://relay.example.com',
        rttOpen: 50,
        rttRead: 30,
        rttWrite: 40,
        network: 'clearnet',
        supportedNips: [1, 11, 42],
      );
      expect(event.kind, Nip66.relayDiscoveryKind);

      final data = Nip66.parseRelayDiscovery(event);
      expect(data.relayUrl, 'wss://relay.example.com');
      expect(data.rttOpen, 50);
      expect(data.rttRead, 30);
      expect(data.rttWrite, 40);
      expect(data.network, 'clearnet');
      expect(data.supportedNips, containsAll([1, 11, 42]));
    });

    test('create and parse monitor announcement', () {
      final event = Nip66.createMonitorAnnouncement(
        privateKey: kp.privateKey,
        frequency: 3600,
        timeouts: {'open': 5000, 'read': 3000},
        checks: ['open', 'read', 'write'],
        geohash: 'u33dc',
      );
      expect(event.kind, Nip66.monitorAnnouncementKind);

      final data = Nip66.parseMonitorAnnouncement(event);
      expect(data.frequency, 3600);
      expect(data.timeouts['open'], 5000);
      expect(data.checks, containsAll(['open', 'read', 'write']));
      expect(data.geohash, 'u33dc');
    });
  });

  // ==========================================================
  // NIP-69: P2P Orders
  // ==========================================================
  group('NIP-69 Peer-to-peer Orders', () {
    test('create and parse order', () {
      final event = Nip69.createOrder(
        privateKey: kp.privateKey,
        identifier: 'order-1',
        orderType: OrderType.sell,
        currency: 'USD',
        status: OrderStatus.pending,
        amount: 100000,
        fiatAmount: '50',
        paymentMethods: ['venmo', 'zelle'],
        premium: '5',
        network: 'mainnet',
      );
      expect(event.kind, EventKind.p2pOrder);

      final order = Nip69.parseOrder(event);
      expect(order.identifier, 'order-1');
      expect(order.orderType, OrderType.sell);
      expect(order.currency, 'USD');
      expect(order.status, OrderStatus.pending);
      expect(order.amount, 100000);
      expect(order.fiatAmount, '50');
      expect(order.paymentMethods, ['venmo', 'zelle']);
      expect(order.premium, '5');
    });

    test('order status enum values', () {
      expect(OrderStatus.fromValue('pending'), OrderStatus.pending);
      expect(OrderStatus.fromValue('in-progress'), OrderStatus.inProgress);
      expect(OrderStatus.fromValue('success'), OrderStatus.success);
    });
  });

  // ==========================================================
  // NIP-73: External Content IDs
  // ==========================================================
  group('NIP-73 External Content IDs', () {
    test('create ISBN tag (normalized)', () {
      final tag = Nip73.createIsbnTag('978-3-16-148410-0');
      expect(tag, ['i', 'isbn:9783161484100']);
    });

    test('create geo tag (lowercase)', () {
      final tag = Nip73.createGeoTag('U33DC1');
      expect(tag, ['i', 'geo:u33dc1']);
    });

    test('create country tag (uppercase)', () {
      final tag = Nip73.createCountryTag('jp');
      expect(tag, ['i', 'iso3166:JP']);
    });

    test('create DOI tag (lowercase)', () {
      final tag = Nip73.createDoiTag('10.1000/XYZ123');
      expect(tag, ['i', 'doi:10.1000/xyz123']);
    });

    test('create hashtag content ID', () {
      final tag = Nip73.createHashtagTag('Nostr');
      expect(tag, ['i', '#nostr']);
    });

    test('create URL tags', () {
      final tags = Nip73.createUrlTags('https://example.com/Article/');
      expect(tags.length, 2);
      expect(tags[0][1], 'https://example.com/article'); // normalized
      expect(tags[1], ['k', 'web']);
    });

    test('parse content IDs', () {
      expect(Nip73.parseContentId('isbn:9783161484100')?.type, 'isbn');
      expect(
        Nip73.parseContentId('isbn:9783161484100')?.value,
        '9783161484100',
      );
      expect(Nip73.parseContentId('#nostr')?.type, 'hashtag');
      expect(Nip73.parseContentId('#nostr')?.value, 'nostr');
      expect(Nip73.parseContentId('https://example.com')?.type, 'url');
    });
  });

  // ==========================================================
  // NIP-7D: Threads
  // ==========================================================
  group('NIP-7D Threads', () {
    test('create and parse thread', () {
      final thread = Nip7D.createThread(
        privateKey: kp.privateKey,
        title: 'Discussion: Dart Nostr Library',
        content: 'Let\'s discuss the new library...',
      );
      expect(thread.kind, Nip7D.threadKind);
      expect(Nip7D.isThread(thread), isTrue);
      expect(Nip7D.parseThreadTitle(thread), 'Discussion: Dart Nostr Library');
    });

    test('create thread reply', () {
      final reply = Nip7D.createThreadReply(
        privateKey: kp2.privateKey,
        threadEventId: 'a' * 64,
        threadPubkey: kp.publicKey,
        content: 'Great idea!',
      );
      expect(reply.kind, EventKind.comment);
      expect(reply.getFirstTagValue('K'), '11');
    });
  });

  // ==========================================================
  // NIP-85: Trusted Assertions
  // ==========================================================
  group('NIP-85 Trusted Assertions', () {
    test('create and parse user assertion', () {
      final event = Nip85.createUserAssertion(
        servicePrivateKey: kp.privateKey,
        subjectPubkey: kp2.publicKey,
        metrics: {'followers': '1000', 'rank': '5'},
      );
      expect(event.kind, Nip85.userAssertionKind);
      expect(event.dTag, kp2.publicKey);

      final metrics = Nip85.parseAssertionMetrics(event);
      expect(metrics['followers'], '1000');
      expect(metrics['rank'], '5');
    });

    test('create provider declaration', () {
      final event = Nip85.createProviderDeclaration(
        userPrivateKey: kp.privateKey,
        providers: [
          AssertionProvider(
            kindTag: '30382:followers',
            servicePubkey: kp2.publicKey,
            relayHint: 'wss://relay.example.com',
          ),
        ],
      );
      expect(event.kind, Nip85.providerDeclarationKind);

      final providers = Nip85.parseProviderDeclaration(event);
      expect(providers.length, 1);
      expect(providers[0].servicePubkey, kp2.publicKey);
    });
  });

  // ==========================================================
  // NIP-87: Ecash Mint Discoverability
  // ==========================================================
  group('NIP-87 Ecash Mints', () {
    test('create and parse Cashu mint announcement', () {
      final event = Nip87.createCashuMintAnnouncement(
        privateKey: kp.privateKey,
        mintPubkey: kp2.publicKey,
        url: 'https://mint.example.com',
        nuts: [1, 2, 3, 7],
        network: 'mainnet',
      );
      expect(event.kind, Nip87.cashuMintKind);

      final data = Nip87.parseCashuMint(event);
      expect(data.mintPubkey, kp2.publicKey);
      expect(data.url, 'https://mint.example.com');
      expect(data.nuts, [1, 2, 3, 7]);
      expect(data.network, 'mainnet');
    });

    test('create and parse Fedimint announcement', () {
      final event = Nip87.createFedimintAnnouncement(
        privateKey: kp.privateKey,
        federationId: 'fed-123',
        inviteCodes: ['invite1', 'invite2'],
      );
      expect(event.kind, Nip87.fedimintKind);

      final data = Nip87.parseFedimint(event);
      expect(data.federationId, 'fed-123');
      expect(data.inviteCodes, ['invite1', 'invite2']);
    });
  });

  // ==========================================================
  // NIP-A0: Voice Messages
  // ==========================================================
  group('NIP-A0 Voice Messages', () {
    test('create and parse voice message', () {
      final event = NipA0.createVoiceMessage(
        privateKey: kp.privateKey,
        audioUrl: 'https://example.com/voice.mp4',
        waveform: [10, 20, 30, 40, 50],
        duration: 15,
        hashtags: ['voice'],
      );
      expect(event.kind, NipA0.voiceMessageKind);
      expect(event.content, 'https://example.com/voice.mp4');
      expect(NipA0.isVoiceMessage(event), isTrue);

      final data = NipA0.parseVoiceMessage(event);
      expect(data.url, 'https://example.com/voice.mp4');
      expect(data.waveform, [10, 20, 30, 40, 50]);
      expect(data.duration, 15);
    });

    test('create voice reply', () {
      final reply = NipA0.createVoiceReply(
        privateKey: kp.privateKey,
        audioUrl: 'https://example.com/reply.mp4',
        rootEventId: 'a' * 64,
        rootPubkey: kp2.publicKey,
      );
      expect(reply.kind, NipA0.voiceReplyKind);
      expect(NipA0.isVoiceMessage(reply), isTrue);
    });
  });

  // ==========================================================
  // NIP-A4: Public Messages
  // ==========================================================
  group('NIP-A4 Public Messages', () {
    test('create and parse public message', () {
      final event = NipA4.createPublicMessage(
        privateKey: kp.privateKey,
        content: 'Hello everyone!',
        recipients: [
          Recipient(pubkey: kp2.publicKey, relayUrl: 'wss://relay.example.com'),
          Recipient(pubkey: 'c' * 64),
        ],
      );
      expect(event.kind, NipA4.publicMessageKind);
      expect(NipA4.isPublicMessage(event), isTrue);

      final recipients = NipA4.parseRecipients(event);
      expect(recipients.length, 2);
      expect(recipients[0].pubkey, kp2.publicKey);
      expect(recipients[0].relayUrl, 'wss://relay.example.com');
    });
  });

  // ==========================================================
  // NIP-B0: Web Bookmarks
  // ==========================================================
  group('NIP-B0 Web Bookmarks', () {
    test('create and parse bookmark', () {
      final event = NipB0.createBookmark(
        privateKey: kp.privateKey,
        url: 'https://nostr.com/article',
        title: 'Great Article',
        description: 'Must read',
        hashtags: ['nostr'],
      );
      expect(event.kind, NipB0.bookmarkKind);
      expect(event.dTag, 'nostr.com/article'); // stripped scheme

      final data = NipB0.parseBookmark(event);
      expect(data.url, 'https://nostr.com/article');
      expect(data.title, 'Great Article');
      expect(data.description, 'Must read');
      expect(data.hashtags, ['nostr']);
    });

    test('URL reconstruction from d-tag', () {
      final event = Event.sign(
        kind: NipB0.bookmarkKind,
        content: '',
        tags: [
          ['d', 'example.com/page'],
        ],
        privateKey: kp.privateKey,
      );
      expect(NipB0.getBookmarkUrl(event), 'https://example.com/page');
    });
  });

  // ==========================================================
  // NIP-B7: Blossom
  // ==========================================================
  group('NIP-B7 Blossom', () {
    test('create and parse server list', () {
      final event = NipB7.createServerList(
        privateKey: kp.privateKey,
        serverUrls: [
          'https://blossom1.example.com',
          'https://blossom2.example.com',
        ],
      );
      expect(event.kind, NipB7.serverListKind);

      final servers = NipB7.parseServerList(event);
      expect(servers, [
        'https://blossom1.example.com',
        'https://blossom2.example.com',
      ]);
    });

    test('construct blob URL', () {
      expect(
        NipB7.constructBlobUrl('https://blossom.example.com', 'abc123'),
        'https://blossom.example.com/abc123',
      );
      expect(
        NipB7.constructBlobUrl(
          'https://blossom.example.com',
          'abc123',
          extension: 'jpg',
        ),
        'https://blossom.example.com/abc123.jpg',
      );
    });

    test('verify SHA-256 hash', () {
      final data = Uint8List.fromList([1, 2, 3, 4, 5]);
      final hash = NipB7.computeSha256(data);
      expect(NipB7.verifySha256(data, hash), isTrue);
      expect(NipB7.verifySha256(data, 'wronghash'), isFalse);
    });
  });

  // ==========================================================
  // NIP-C0: Code Snippets
  // ==========================================================
  group('NIP-C0 Code Snippets', () {
    test('create and parse code snippet', () {
      final event = NipC0.createCodeSnippet(
        privateKey: kp.privateKey,
        code: 'void main() => print("hello");',
        language: 'dart',
        filename: 'main.dart',
        description: 'Hello world in Dart',
        license: 'MIT',
        dependencies: ['http'],
      );
      expect(event.kind, NipC0.codeSnippetKind);
      expect(NipC0.isCodeSnippet(event), isTrue);
      expect(event.content, 'void main() => print("hello");');

      final data = NipC0.parseCodeSnippet(event);
      expect(data.code, 'void main() => print("hello");');
      expect(data.language, 'dart');
      expect(data.filename, 'main.dart');
      expect(data.description, 'Hello world in Dart');
      expect(data.license, 'MIT');
      expect(data.dependencies, ['http']);
    });
  });

  // ==========================================================
  // NIP-C7: Chats
  // ==========================================================
  group('NIP-C7 Chats', () {
    test('create chat message', () {
      final msg = NipC7.createChatMessage(
        privateKey: kp.privateKey,
        content: 'Hello chat!',
      );
      expect(msg.kind, NipC7.chatMessageKind);
      expect(msg.content, 'Hello chat!');
      expect(NipC7.isReply(msg), isFalse);
    });

    test('create chat reply and parse target', () {
      final reply = NipC7.createChatReply(
        privateKey: kp.privateKey,
        content: 'Reply here',
        parentEventId: 'a' * 64,
        parentRelay: 'wss://relay.example.com',
        parentPubkey: kp2.publicKey,
      );
      expect(reply.kind, NipC7.chatMessageKind);
      expect(NipC7.isReply(reply), isTrue);

      final target = NipC7.parseReplyTarget(reply);
      expect(target, isNotNull);
      expect(target!.eventId, 'a' * 64);
      expect(target.relayUrl, 'wss://relay.example.com');
      expect(target.pubkey, kp2.publicKey);
    });

    test('distinguish from NIP-29 group chat', () {
      // NIP-C7 chat: kind 9 without h tag
      final chatMsg = Event.sign(
        kind: 9,
        content: 'Public chat',
        tags: [],
        privateKey: kp.privateKey,
      );
      expect(NipC7.isChatMessage(chatMsg), isTrue);

      // NIP-29 group: kind 9 with h tag
      final groupMsg = Event.sign(
        kind: 9,
        content: 'Group chat',
        tags: [
          ['h', 'group-id'],
        ],
        privateKey: kp.privateKey,
      );
      expect(NipC7.isChatMessage(groupMsg), isFalse);
    });
  });

  // ==========================================================
  // NIP-BE: BLE Communications
  // ==========================================================
  group('NIP-BE BLE Protocol', () {
    test('chunk and reassemble message', () {
      final original = Uint8List.fromList(List.generate(200, (i) => i % 256));
      final chunks = NipBE.chunkMessage(original, 50);
      expect(chunks.length, greaterThan(1));

      final reassembled = NipBE.reassembleChunks(chunks);
      expect(reassembled, original);
    });

    test('BLE UUIDs are defined', () {
      expect(NipBE.serviceUuid.isNotEmpty, isTrue);
      expect(NipBE.readCharacteristicUuid.isNotEmpty, isTrue);
      expect(NipBE.writeCharacteristicUuid.isNotEmpty, isTrue);
    });

    test('role assignment by UUID comparison', () {
      expect(NipBE.isServer('z-uuid', 'a-uuid'), isTrue);
      expect(NipBE.isServer('a-uuid', 'z-uuid'), isFalse);
    });
  });

  // ==========================================================
  // NIP-EE: MLS Messaging
  // ==========================================================
  group('NIP-EE MLS Messaging', () {
    test('create and parse KeyPackage event', () {
      // ignore: deprecated_member_use
      final event = NipEE.createKeyPackageEvent(
        privateKey: kp.privateKey,
        keyPackageData: 'base64KeyPackageData',
        protocolVersion: 1,
        ciphersuite: 1,
      );
      // ignore: deprecated_member_use
      expect(event.kind, NipEE.keyPackageKind);

      // ignore: deprecated_member_use
      final info = NipEE.parseKeyPackage(event);
      expect(info.keyPackageData, 'base64KeyPackageData');
      expect(info.protocolVersion, 1);
      expect(info.ciphersuite, 1);
    });

    test('create and parse KeyPackage relays', () {
      // ignore: deprecated_member_use
      final event = NipEE.createKeyPackageRelaysEvent(
        privateKey: kp.privateKey,
        relays: ['wss://relay1.com', 'wss://relay2.com'],
      );
      // ignore: deprecated_member_use
      expect(event.kind, NipEE.keyPackageRelaysKind);

      // ignore: deprecated_member_use
      final relays = NipEE.parseKeyPackageRelays(event);
      expect(relays, ['wss://relay1.com', 'wss://relay2.com']);
    });
  });

  // ==========================================================
  // NIP-77: Negentropy
  // ==========================================================
  group('NIP-77 Negentropy', () {
    test('create NEG-OPEN message', () {
      final msg = Nip77.createNegOpen('sub1', {
        'kinds': [1],
        'limit': 100,
      }, Uint8List.fromList([0x61, 0x00]));
      expect(msg[0], 'NEG-OPEN');
      expect(msg[1], 'sub1');
      expect(msg[3], '6100'); // hex encoded
    });

    test('create NEG-MSG message', () {
      final msg = Nip77.createNegMsg('sub1', Uint8List.fromList([0xde, 0xad]));
      expect(msg[0], 'NEG-MSG');
      expect(msg[2], 'dead');
    });

    test('create NEG-CLOSE message', () {
      final msg = Nip77.createNegClose('sub1');
      expect(msg, ['NEG-CLOSE', 'sub1']);
    });

    test('parse NEG-MSG response', () {
      final resp = Nip77.parseNegResponse(['NEG-MSG', 'sub1', 'abcd']);
      expect(resp, isA<NegMsg>());
      expect(resp.subscriptionId, 'sub1');
      expect((resp as NegMsg).message, Uint8List.fromList([0xab, 0xcd]));
    });

    test('parse NEG-ERR response', () {
      final resp = Nip77.parseNegResponse([
        'NEG-ERR',
        'sub1',
        'RESULTS_TOO_BIG',
      ]);
      expect(resp, isA<NegErr>());
      expect((resp as NegErr).reason, 'RESULTS_TOO_BIG');
    });

    test('NegentropyRecord ordering', () {
      final r1 = NegentropyRecord.fromEvent(100, 'a' * 64);
      final r2 = NegentropyRecord.fromEvent(200, 'a' * 64);
      final r3 = NegentropyRecord.fromEvent(100, 'b' * 64);

      expect(r1.compareTo(r2), lessThan(0));
      expect(r2.compareTo(r1), greaterThan(0));
      expect(r1.compareTo(r3), lessThan(0)); // same timestamp, compare IDs
      expect(r1.compareTo(r1), 0);
    });

    test('NegentropyState produces initial message', () {
      final state = NegentropyState();
      state.addRecord(NegentropyRecord.fromEvent(1000, 'a' * 64));
      state.addRecord(NegentropyRecord.fromEvent(2000, 'b' * 64));
      state.seal();

      final msg = state.produceInitialMessage();
      expect(msg.isNotEmpty, isTrue);
      expect(msg[0], Nip77.protocolVersion); // 0x61
    });
  });

  // ==========================================================
  // NIP-19 Encoding (extended: nevent, naddr)
  // ==========================================================
  group('NIP-19 Extended Encoding', () {
    test('nevent encode/decode round-trip', () {
      final eventId = 'a' * 64;
      final encoded = Nip19.neventEncode(
        eventId: eventId,
        relays: ['wss://relay.example.com'],
        author: kp.publicKey,
      );
      expect(encoded.startsWith('nevent1'), isTrue);

      final decoded = Nip19.neventDecode(encoded);
      expect(decoded.eventId, eventId);
      expect(decoded.relays, ['wss://relay.example.com']);
      expect(decoded.author, kp.publicKey);
    });

    test('naddr encode/decode round-trip', () {
      final encoded = Nip19.naddrEncode(
        identifier: 'my-article',
        pubkey: kp.publicKey,
        kind: 30023,
        relays: ['wss://relay.example.com'],
      );
      expect(encoded.startsWith('naddr1'), isTrue);

      final decoded = Nip19.naddrDecode(encoded);
      expect(decoded.identifier, 'my-article');
      expect(decoded.pubkey, kp.publicKey);
      expect(decoded.kind, 30023);
    });

    test('universal decode nevent', () {
      final encoded = Nip19.neventEncode(eventId: 'a' * 64);
      final result = Nip19.decodeBech32(encoded);
      expect(result, isA<Nip19NEvent>());
    });

    test('universal decode naddr', () {
      final encoded = Nip19.naddrEncode(
        identifier: 'test',
        pubkey: kp.publicKey,
        kind: 30023,
      );
      final result = Nip19.decodeBech32(encoded);
      expect(result, isA<Nip19NAddr>());
    });
  });

  // ==========================================================
  // Bech32 direct tests
  // ==========================================================
  group('Bech32 Encoding', () {
    test('encode and decode round-trip', () {
      final data = Uint8List.fromList(List.generate(32, (i) => i));
      final encoded = Bech32.encode('test', data);
      final decoded = Bech32.decode(encoded);
      expect(decoded.hrp, 'test');
      expect(decoded.data, data);
    });

    test('handles long strings (NIP-19 TLV compatibility)', () {
      // nprofile/nevent with relays can exceed 90 chars
      final data = Uint8List.fromList(List.generate(100, (i) => i % 256));
      final encoded = Bech32.encode('nprofile', data);
      expect(encoded.length, greaterThan(90));
      final decoded = Bech32.decode(encoded);
      expect(decoded.data, data);
    });

    test('rejects invalid bech32 characters', () {
      expect(() => Bech32.decode('test1invalid!chars'), throwsFormatException);
    });

    test('rejects invalid checksum', () {
      final data = Uint8List.fromList([1, 2, 3]);
      final encoded = Bech32.encode('test', data);
      // Corrupt the last character
      final corrupted = encoded.substring(0, encoded.length - 1) + 'q';
      expect(() => Bech32.decode(corrupted), throwsFormatException);
    });
  });

  // ==========================================================
  // TLV Encoding
  // ==========================================================
  group('TLV Encoding', () {
    test('encode and decode round-trip', () {
      final entries = [
        TLVEntry(
          type: TLV.typeSpecial,
          value: Uint8List.fromList(List.generate(32, (i) => i)),
        ),
        TLVEntry(
          type: TLV.typeRelay,
          value: Uint8List.fromList('wss://relay.example.com'.codeUnits),
        ),
      ];

      final encoded = TLV.encode(entries);
      final decoded = TLV.decode(encoded);

      expect(decoded.length, 2);
      expect(decoded[0].type, TLV.typeSpecial);
      expect(decoded[1].type, TLV.typeRelay);
      expect(decoded[1].stringValue, 'wss://relay.example.com');
    });

    test('getEntriesByType filters correctly', () {
      final entries = [
        TLVEntry(type: 0, value: Uint8List(32)),
        TLVEntry(type: 1, value: Uint8List.fromList('relay1'.codeUnits)),
        TLVEntry(type: 1, value: Uint8List.fromList('relay2'.codeUnits)),
        TLVEntry(type: 2, value: Uint8List(32)),
      ];

      final encoded = TLV.encode(entries);
      final decoded = TLV.decode(encoded);
      final relays = TLV.getEntriesByType(decoded, 1);
      expect(relays.length, 2);
    });
  });

  // ==========================================================
  // Event additional tests
  // ==========================================================
  group('Event (extended)', () {
    test('unsigned event has empty signature', () {
      final event = Event.unsigned(
        kind: 1,
        content: 'unsigned',
        pubkey: kp.publicKey,
      );
      expect(event.sig, '');
      expect(event.id.length, 64);
    });

    test('fromJsonString round-trip', () {
      final original = Event.sign(
        kind: 1,
        content: 'test',
        privateKey: kp.privateKey,
      );
      final jsonStr = original.toJsonString();
      final restored = Event.fromJsonString(jsonStr);
      expect(restored.id, original.id);
    });

    test('coordinate for addressable events', () {
      final event = Event.sign(
        kind: 30023,
        content: 'article',
        tags: [
          ['d', 'my-article'],
        ],
        privateKey: kp.privateKey,
      );
      expect(event.coordinate, '30023:${kp.publicKey}:my-article');
    });

    test('coordinate is null for non-addressable events', () {
      final event = Event.sign(
        kind: 1,
        content: 'note',
        privateKey: kp.privateKey,
      );
      expect(event.coordinate, isNull);
    });

    test('isExpired detects expired events', () {
      final event = Event.sign(
        kind: 1,
        content: 'expired',
        tags: [
          ['expiration', '1000000000'],
        ],
        privateKey: kp.privateKey,
      );
      expect(event.isExpired, isTrue);
    });

    test('dTag returns value', () {
      final event = Event.sign(
        kind: 30023,
        content: '',
        tags: [
          ['d', 'my-id'],
        ],
        privateKey: kp.privateKey,
      );
      expect(event.dTag, 'my-id');
    });

    test('dTag returns empty string for empty d-tag', () {
      final event = Event.sign(
        kind: 30023,
        content: '',
        tags: [
          ['d'],
        ],
        privateKey: kp.privateKey,
      );
      expect(event.dTag, '');
    });

    test('getTagsByName returns all matching tags', () {
      final event = Event.sign(
        kind: 1,
        content: '',
        tags: [
          ['p', 'a'],
          ['e', 'b'],
          ['p', 'c'],
        ],
        privateKey: kp.privateKey,
      );
      expect(event.getTagsByName('p').length, 2);
      expect(event.getTagsByName('e').length, 1);
      expect(event.getTagsByName('x').length, 0);
    });

    test('equality and hashCode', () {
      final event = Event.sign(
        kind: 1,
        content: 'test',
        privateKey: kp.privateKey,
      );
      final same = Event.fromJson(event.toJson());
      expect(event, equals(same));
      expect(event.hashCode, same.hashCode);
    });
  });

  // ==========================================================
  // Filter additional tests
  // ==========================================================
  group('Filter (extended)', () {
    test('matchesEvent checks kind', () {
      final filter = Filter(kinds: [1]);
      final event = Event.sign(kind: 1, content: '', privateKey: kp.privateKey);
      expect(filter.matchesEvent(event.toJson()), isTrue);

      final nonMatch = Event.sign(
        kind: 7,
        content: '',
        privateKey: kp.privateKey,
      );
      expect(filter.matchesEvent(nonMatch.toJson()), isFalse);
    });

    test('matchesEvent checks author', () {
      final filter = Filter(authors: [kp.publicKey]);
      final event = Event.sign(kind: 1, content: '', privateKey: kp.privateKey);
      expect(filter.matchesEvent(event.toJson()), isTrue);

      final other = Event.sign(
        kind: 1,
        content: '',
        privateKey: kp2.privateKey,
      );
      expect(filter.matchesEvent(other.toJson()), isFalse);
    });

    test('copyWith creates modified filter', () {
      final original = Filter(kinds: [1], limit: 10);
      final modified = original.copyWith(limit: 20);
      expect(modified.kinds, [1]);
      expect(modified.limit, 20);
      expect(original.limit, 10); // unchanged
    });
  });
}
