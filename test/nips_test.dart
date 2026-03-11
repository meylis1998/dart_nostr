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
  // NIP-03: OpenTimestamps
  // ==========================================================
  group('NIP-03 OpenTimestamps', () {
    test('create and parse attestation', () {
      final event = Nip03.createAttestation(
        privateKey: kp.privateKey,
        eventId: 'a' * 64,
        ots: 'base64OtsProof==',
        relayUrl: 'wss://relay.example.com',
      );
      expect(event.kind, EventKind.openTimestamps);
      expect(event.content, 'base64OtsProof==');
      expect(Nip03.getTimestampedEventId(event), 'a' * 64);
      expect(Nip03.getOtsProof(event), 'base64OtsProof==');
    });
  });

  // ==========================================================
  // NIP-09: Event Deletion
  // ==========================================================
  group('NIP-09 Event Deletion', () {
    test('create deletion request with event IDs', () {
      final event = Nip09.createDeletionRequest(
        privateKey: kp.privateKey,
        eventIds: ['a' * 64, 'b' * 64],
        reason: 'Accidental post',
      );
      expect(event.kind, EventKind.eventDeletion);
      expect(Nip09.getDeletedEventIds(event), ['a' * 64, 'b' * 64]);
      expect(Nip09.getReason(event), 'Accidental post');
    });

    test('create deletion request with addressable coordinates', () {
      final event = Nip09.createDeletionRequest(
        privateKey: kp.privateKey,
        addressableCoordinates: ['30023:${kp.publicKey}:my-article'],
        reason: 'outdated',
      );
      expect(
        Nip09.getDeletedCoordinates(event),
        contains('30023:${kp.publicKey}:my-article'),
      );
    });
  });

  // ==========================================================
  // NIP-13: Proof of Work
  // ==========================================================
  group('NIP-13 Proof of Work', () {
    test('count leading zero bits', () {
      expect(Nip13.countLeadingZeroBits('00ff' + 'a' * 60), 8);
      expect(Nip13.countLeadingZeroBits('000f' + 'a' * 60), 12);
      expect(Nip13.countLeadingZeroBits('ffff' + 'a' * 60), 0);
      expect(Nip13.countLeadingZeroBits('0000' + 'a' * 60), 16);
    });

    test('verify difficulty on event', () {
      // Create an event and check difficulty (likely low for random IDs)
      final event = Event.sign(
        kind: 1,
        content: 'test',
        privateKey: kp.privateKey,
      );
      final bits = Nip13.countLeadingZeroBits(event.id);
      expect(Nip13.verifyDifficulty(event, bits), isTrue);
      expect(Nip13.verifyDifficulty(event, bits + 100), isFalse);
    });
  });

  // ==========================================================
  // NIP-14: Subject Tag
  // ==========================================================
  group('NIP-14 Subject Tag', () {
    test('create and get subject', () {
      final tag = Nip14.createTag('My Subject');
      expect(tag, ['subject', 'My Subject']);

      final event = Event.sign(
        kind: 1,
        content: 'body',
        tags: [tag],
        privateKey: kp.privateKey,
      );
      expect(Nip14.getSubject(event), 'My Subject');
      expect(Nip14.hasSubject(event), isTrue);
    });

    test('returns null when no subject', () {
      final event = Event.sign(kind: 1, content: '', privateKey: kp.privateKey);
      expect(Nip14.getSubject(event), isNull);
      expect(Nip14.hasSubject(event), isFalse);
    });
  });

  // ==========================================================
  // NIP-15: Marketplace
  // ==========================================================
  group('NIP-15 Marketplace', () {
    test('create stall event', () {
      final event = Nip15.createStall(
        privateKey: kp.privateKey,
        identifier: 'my-stall',
        name: 'Test Stall',
        description: 'A test stall',
        currency: 'USD',
        shipping: [ShippingMethod(id: 's1', name: 'Standard', cost: 500)],
      );
      expect(event.kind, EventKind.stall);
      expect(event.dTag, 'my-stall');

      final parsed = Nip15.parseStall(event);
      expect(parsed, isNotNull);
      expect(parsed!['name'], 'Test Stall');
    });

    test('create product event', () {
      final event = Nip15.createProduct(
        privateKey: kp.privateKey,
        identifier: 'prod-1',
        stallId: 'stall-1',
        name: 'Widget',
        price: 999,
        currency: 'USD',
        images: ['https://example.com/img.jpg'],
      );
      expect(event.kind, EventKind.product);
      expect(event.dTag, 'prod-1');
    });
  });

  // ==========================================================
  // NIP-18: Reposts
  // ==========================================================
  group('NIP-18 Reposts', () {
    test('create and parse repost', () {
      final original = Event.sign(
        kind: 1,
        content: 'Original note',
        privateKey: kp2.privateKey,
      );

      final repost = Nip18.createRepost(
        privateKey: kp.privateKey,
        originalEvent: original,
        relayUrl: 'wss://relay.example.com',
      );
      expect(repost.kind, EventKind.repost);
      expect(Nip18.getRepostedEventId(repost), original.id);
      expect(Nip18.getRepostedAuthor(repost), original.pubkey);

      final parsed = Nip18.parseRepostedEvent(repost);
      expect(parsed, isNotNull);
      expect(parsed!.id, original.id);
    });

    test('create generic repost', () {
      final original = Event.sign(
        kind: 30023,
        content: 'Article',
        tags: [
          ['d', 'my-article'],
        ],
        privateKey: kp2.privateKey,
      );

      final repost = Nip18.createGenericRepost(
        privateKey: kp.privateKey,
        originalEvent: original,
      );
      expect(repost.kind, EventKind.genericRepost);
    });
  });

  // ==========================================================
  // NIP-22: Comment
  // ==========================================================
  group('NIP-22 Comment', () {
    test('create comment on nostr event', () {
      final comment = Nip22.createComment(
        privateKey: kp.privateKey,
        content: 'Great post!',
        rootEventId: 'a' * 64,
        rootEventPubkey: kp2.publicKey,
        rootEventKind: 1,
      );
      expect(comment.kind, EventKind.comment);
      expect(comment.content, 'Great post!');

      final root = Nip22.parseRoot(comment);
      expect(root, isA<NostrEventRoot>());
      expect((root as NostrEventRoot).eventId, 'a' * 64);
    });

    test('create comment on external content', () {
      final comment = Nip22.createExternalComment(
        privateKey: kp.privateKey,
        content: 'Nice video!',
        rootUri: 'https://youtube.com/watch?v=abc',
        rootKind: 'https://youtube.com',
      );
      expect(comment.kind, EventKind.comment);

      final root = Nip22.parseRoot(comment);
      expect(root, isA<ExternalRoot>());
    });
  });

  // ==========================================================
  // NIP-23: Long-form Content
  // ==========================================================
  group('NIP-23 Long-form Content', () {
    test('create and parse article', () {
      final article = Nip23.createArticle(
        privateKey: kp.privateKey,
        content: '# My Article\nLong content here...',
        identifier: 'my-article',
        title: 'My Article',
        summary: 'A brief summary',
        image: 'https://example.com/img.jpg',
        hashtags: ['nostr', 'dart'],
      );
      expect(article.kind, EventKind.longFormContent);
      expect(article.dTag, 'my-article');

      final meta = Nip23.parseArticle(article);
      expect(meta.title, 'My Article');
      expect(meta.summary, 'A brief summary');
      expect(meta.image, 'https://example.com/img.jpg');
      expect(meta.hashtags, contains('nostr'));
      expect(meta.content, '# My Article\nLong content here...');
    });

    test('create draft article', () {
      final draft = Nip23.createDraft(
        privateKey: kp.privateKey,
        content: 'Draft...',
        identifier: 'draft-1',
        title: 'WIP',
      );
      expect(draft.kind, EventKind.draftLongFormContent);
    });
  });

  // ==========================================================
  // NIP-24: Metadata
  // ==========================================================
  group('NIP-24 User Metadata', () {
    test('create and parse metadata', () {
      final event = Nip24.createMetadata(
        privateKey: kp.privateKey,
        name: 'alice',
        displayName: 'Alice',
        about: 'Nostr developer',
        picture: 'https://example.com/alice.jpg',
        nip05: 'alice@example.com',
        lud16: 'alice@getalby.com',
      );
      expect(event.kind, EventKind.metadata);

      final meta = Nip24.parseMetadata(event);
      expect(meta, isNotNull);
      expect(meta!.name, 'alice');
      expect(meta.displayName, 'Alice');
      expect(meta.about, 'Nostr developer');
      expect(meta.nip05, 'alice@example.com');
      expect(meta.lud16, 'alice@getalby.com');
      expect(meta.bestName, 'Alice');
    });
  });

  // ==========================================================
  // NIP-25: Reactions (extended)
  // ==========================================================
  group('NIP-25 Reactions (extended)', () {
    test('create dislike reaction', () {
      final reaction = Nip25.dislike(
        privateKey: kp.privateKey,
        eventId: 'a' * 64,
        eventPubkey: kp2.publicKey,
      );
      expect(reaction.content, '-');
      expect(Nip25.isLike(reaction), isFalse);
    });

    test('create custom emoji reaction', () {
      final reaction = Nip25.createReaction(
        privateKey: kp.privateKey,
        eventId: 'a' * 64,
        eventPubkey: kp2.publicKey,
        content: ':fire:',
      );
      expect(reaction.content, ':fire:');
    });
  });

  // ==========================================================
  // NIP-27: Text Note References
  // ==========================================================
  group('NIP-27 Text Note References', () {
    test('mention profile creates nostr: URI', () {
      final mention = Nip27.mentionProfile(kp.publicKey);
      expect(mention.startsWith('nostr:npub1'), isTrue);

      final mentionWithRelays = Nip27.mentionProfile(
        kp.publicKey,
        relays: ['wss://relay.example.com'],
      );
      expect(mentionWithRelays.startsWith('nostr:nprofile1'), isTrue);
    });

    test('mention note creates nostr: URI', () {
      final mention = Nip27.mentionNote('a' * 64);
      expect(mention.startsWith('nostr:note1'), isTrue);

      final mentionWithRelays = Nip27.mentionNote(
        'a' * 64,
        relays: ['wss://relay.example.com'],
      );
      expect(mentionWithRelays.startsWith('nostr:nevent1'), isTrue);
    });

    test('extract references from content', () {
      final npub = Nip19.npubEncode(kp.publicKey);
      final content = 'Hello nostr:$npub world';
      final refs = Nip27.extractReferences(content);
      expect(refs.length, 1);
      expect(refs[0], isA<Nip19Npub>());
    });
  });

  // ==========================================================
  // NIP-28: Public Chat
  // ==========================================================
  group('NIP-28 Public Chat', () {
    test('create channel', () {
      final event = Nip28.createChannel(
        privateKey: kp.privateKey,
        name: 'test-channel',
        about: 'A test channel',
      );
      expect(event.kind, EventKind.channelCreation);

      final meta = Nip28.parseChannelMetadata(event);
      expect(meta, isNotNull);
      expect(meta!.name, 'test-channel');
      expect(meta.about, 'A test channel');
    });

    test('send channel message', () {
      final msg = Nip28.sendChannelMessage(
        privateKey: kp.privateKey,
        channelCreateEventId: 'a' * 64,
        content: 'Hello channel!',
        relayUrl: 'wss://relay.example.com',
      );
      expect(msg.kind, EventKind.channelMessage);
      expect(msg.content, 'Hello channel!');
    });
  });

  // ==========================================================
  // NIP-29: Relay-based Groups
  // ==========================================================
  group('NIP-29 Relay-based Groups', () {
    test('create group message', () {
      final msg = Nip29.createGroupMessage(
        privateKey: kp.privateKey,
        groupId: 'test-group',
        content: 'Hello group!',
      );
      expect(msg.kind, EventKind.groupChatMessage);
      expect(Nip29.getGroupId(msg), 'test-group');
    });

    test('create group thread', () {
      final thread = Nip29.createGroupThread(
        privateKey: kp.privateKey,
        groupId: 'test-group',
        content: 'Thread content',
        subject: 'Thread Title',
      );
      expect(thread.kind, EventKind.groupThread);
      expect(Nip29.getGroupId(thread), 'test-group');
    });
  });

  // ==========================================================
  // NIP-30: Custom Emoji
  // ==========================================================
  group('NIP-30 Custom Emoji', () {
    test('create emoji tags and parse', () {
      final emojis = {
        'soapbox': 'https://example.com/soapbox.png',
        'nostr': 'https://example.com/nostr.png',
      };
      final tags = Nip30.createEmojiTags(emojis);
      expect(tags.length, 2);
      expect(tags[0][0], 'emoji');
      expect(tags[0][1], 'soapbox');
      expect(tags[0][2], 'https://example.com/soapbox.png');

      final event = Event.sign(
        kind: 1,
        content: 'Love :soapbox: and :nostr:!',
        tags: tags,
        privateKey: kp.privateKey,
      );
      final parsed = Nip30.parseEmojis(event);
      expect(parsed['soapbox'], 'https://example.com/soapbox.png');

      final shortcuts = Nip30.findEmojiShortcodes(event.content);
      expect(shortcuts, containsAll(['soapbox', 'nostr']));
    });
  });

  // ==========================================================
  // NIP-31: Alt Tags
  // ==========================================================
  group('NIP-31 Unknown Events', () {
    test('create and get alt tag', () {
      final tag = Nip31.createAltTag('A poll event');
      expect(tag, ['alt', 'A poll event']);

      final event = Event.sign(
        kind: 9999,
        content: '',
        tags: [tag],
        privateKey: kp.privateKey,
      );
      expect(Nip31.getAltDescription(event), 'A poll event');
      expect(Nip31.hasAltTag(event), isTrue);
    });

    test('no alt tag returns null', () {
      final event = Event.sign(kind: 1, content: '', privateKey: kp.privateKey);
      expect(Nip31.getAltDescription(event), isNull);
      expect(Nip31.hasAltTag(event), isFalse);
    });
  });

  // ==========================================================
  // NIP-32: Labeling
  // ==========================================================
  group('NIP-32 Labeling', () {
    test('create and parse event label', () {
      final event = Nip32.createEventLabel(
        privateKey: kp.privateKey,
        eventId: 'a' * 64,
        eventPubkey: kp2.publicKey,
        labelNamespace: 'ugc',
        labels: ['funny', 'educational'],
      );
      expect(event.kind, EventKind.label);

      final data = Nip32.parseLabels(event);
      expect(data.namespaces, contains('ugc'));
      expect(
        data.labels.map((e) => e.label),
        containsAll(['funny', 'educational']),
      );
    });
  });

  // ==========================================================
  // NIP-34: Git Stuff
  // ==========================================================
  group('NIP-34 Git Stuff', () {
    test('create repository announcement', () {
      final event = Nip34.createRepository(
        privateKey: kp.privateKey,
        identifier: 'my-repo',
        name: 'My Repo',
        description: 'A cool repo',
        cloneUrl: 'https://github.com/example/repo.git',
      );
      expect(event.kind, EventKind.repositoryAnnouncement);
      expect(event.dTag, 'my-repo');
    });

    test('create issue', () {
      final event = Nip34.createIssue(
        privateKey: kp.privateKey,
        repoCoordinate: '30617:${kp.publicKey}:my-repo',
        title: 'Bug report',
        content: 'Something is broken',
      );
      expect(event.kind, EventKind.issue);
    });
  });

  // ==========================================================
  // NIP-35: Torrents
  // ==========================================================
  group('NIP-35 Torrents', () {
    test('create and parse torrent', () {
      final event = Nip35.createTorrent(
        privateKey: kp.privateKey,
        title: 'My Torrent',
        btih: 'abc123hash',
        trackers: ['udp://tracker.example.com:6969'],
        files: [TorrentFile(name: 'file.txt', size: 1024)],
        hashtags: ['nostr'],
      );
      expect(event.kind, EventKind.torrent);

      final data = Nip35.parseTorrent(event);
      expect(data, isNotNull);
      expect(data!.title, 'My Torrent');
      expect(data.btih, 'abc123hash');
    });
  });

  // ==========================================================
  // NIP-36: Content Warning
  // ==========================================================
  group('NIP-36 Sensitive Content', () {
    test('create and detect content warning', () {
      final tag = Nip36.createTag('nudity');
      final event = Event.sign(
        kind: 1,
        content: 'NSFW content',
        tags: [tag],
        privateKey: kp.privateKey,
      );
      expect(Nip36.hasContentWarning(event), isTrue);
      expect(Nip36.getContentWarning(event), 'nudity');
    });

    test('no content warning', () {
      final event = Event.sign(
        kind: 1,
        content: 'safe',
        privateKey: kp.privateKey,
      );
      expect(Nip36.hasContentWarning(event), isFalse);
      expect(Nip36.getContentWarning(event), isNull);
    });
  });

  // ==========================================================
  // NIP-37: Drafts
  // ==========================================================
  group('NIP-37 Draft Events', () {
    test('create draft and check kind', () {
      final draft = Nip37.createDraft(
        privateKey: kp.privateKey,
        targetKind: 1,
        identifier: 'draft-1',
        content: 'Work in progress...',
        targetTags: [
          ['t', 'nostr'],
        ],
      );
      expect(draft.kind, Nip37.draftKind);
      expect(Nip37.isDraft(draft), isTrue);
      expect(Nip37.getTargetKind(draft), 1);
    });
  });

  // ==========================================================
  // NIP-38: User Statuses
  // ==========================================================
  group('NIP-38 User Statuses', () {
    test('create general status', () {
      final event = Nip38.createGeneralStatus(
        privateKey: kp.privateKey,
        content: 'Working on dart_nostr',
      );
      expect(event.kind, EventKind.userStatus);
      expect(Nip38.getStatusType(event), 'general');
    });

    test('create music status', () {
      final event = Nip38.createMusicStatus(
        privateKey: kp.privateKey,
        content: 'Listening to Nostr FM',
        url: 'https://music.example.com/track',
      );
      expect(Nip38.getStatusType(event), 'music');
      expect(Nip38.getStatusUrl(event), 'https://music.example.com/track');
    });
  });

  // ==========================================================
  // NIP-39: External Identities
  // ==========================================================
  group('NIP-39 External Identities', () {
    test('create and parse identity tags', () {
      final tag = Nip39.createIdentityTag(
        platform: 'github',
        identity: 'alice',
        proof: 'https://gist.github.com/alice/proof',
      );
      expect(tag[0], 'i');
      expect(tag[1], 'github:alice');
      expect(tag[2], 'https://gist.github.com/alice/proof');

      final event = Event.sign(
        kind: 0,
        content: '{}',
        tags: [tag],
        privateKey: kp.privateKey,
      );
      final identities = Nip39.parseIdentities(event);
      expect(identities.length, 1);
      expect(identities[0].platform, 'github');
      expect(identities[0].identity, 'alice');
    });
  });

  // ==========================================================
  // NIP-40: Expiration
  // ==========================================================
  group('NIP-40 Expiration', () {
    test('create expiration tag', () {
      final tag = Nip40.createTag(1700000000);
      expect(tag, ['expiration', '1700000000']);
    });

    test('detect expired event', () {
      final event = Event.sign(
        kind: 1,
        content: 'expired',
        tags: [
          ['expiration', '1000000000'],
        ], // Well in the past
        privateKey: kp.privateKey,
      );
      expect(Nip40.isExpired(event), isTrue);
      expect(Nip40.hasExpiration(event), isTrue);
      expect(Nip40.getExpiration(event), 1000000000);
    });

    test('non-expired event', () {
      final future = (DateTime.now().millisecondsSinceEpoch ~/ 1000) + 999999;
      final event = Event.sign(
        kind: 1,
        content: 'not expired',
        tags: [
          ['expiration', future.toString()],
        ],
        privateKey: kp.privateKey,
      );
      expect(Nip40.isExpired(event), isFalse);
    });

    test('event without expiration', () {
      final event = Event.sign(kind: 1, content: '', privateKey: kp.privateKey);
      expect(Nip40.hasExpiration(event), isFalse);
      expect(Nip40.isExpired(event), isFalse);
      expect(Nip40.getExpiration(event), isNull);
    });
  });

  // ==========================================================
  // NIP-42: Auth
  // ==========================================================
  group('NIP-42 Authentication', () {
    test('create and validate auth event', () {
      final event = Nip42.createAuthEvent(
        privateKey: kp.privateKey,
        challenge: 'test-challenge-123',
        relayUrl: 'wss://relay.example.com',
      );
      expect(event.kind, EventKind.clientAuth);
      expect(
        Nip42.isValidAuthEvent(
          event,
          'test-challenge-123',
          'wss://relay.example.com',
        ),
        isTrue,
      );
    });

    test('reject auth event with wrong challenge', () {
      final event = Nip42.createAuthEvent(
        privateKey: kp.privateKey,
        challenge: 'challenge-a',
        relayUrl: 'wss://relay.example.com',
      );
      expect(
        Nip42.isValidAuthEvent(event, 'challenge-b', 'wss://relay.example.com'),
        isFalse,
      );
    });

    test('reject auth event with wrong relay', () {
      final event = Nip42.createAuthEvent(
        privateKey: kp.privateKey,
        challenge: 'challenge',
        relayUrl: 'wss://relay-a.example.com',
      );
      expect(
        Nip42.isValidAuthEvent(event, 'challenge', 'wss://relay-b.example.com'),
        isFalse,
      );
    });
  });

  // ==========================================================
  // NIP-45: Counting
  // ==========================================================
  group('NIP-45 Counting', () {
    test('create count filters', () {
      final f1 = Nip45.countFollowers(kp.publicKey);
      expect(f1.kinds, [3]);
      expect(f1.tags?['p'], [kp.publicKey]);

      final f2 = Nip45.countReactions('a' * 64);
      expect(f2.kinds, [7]);

      final f3 = Nip45.countZaps('a' * 64);
      expect(f3.kinds, [9735]);
    });
  });

  // ==========================================================
  // NIP-48: Proxy Tags
  // ==========================================================
  group('NIP-48 Proxy Tags', () {
    test('create and parse proxy info', () {
      final tag = Nip48.createTag(
        'https://mastodon.social/@alice/123',
        Nip48.protocolActivityPub,
      );
      final event = Event.sign(
        kind: 1,
        content: 'Cross-posted',
        tags: [tag],
        privateKey: kp.privateKey,
      );

      expect(Nip48.isProxied(event), isTrue);
      final info = Nip48.getProxyInfo(event);
      expect(info, isNotNull);
      expect(info!.protocol, Nip48.protocolActivityPub);
    });
  });

  // ==========================================================
  // NIP-50: Search
  // ==========================================================
  group('NIP-50 Search', () {
    test('create search filter', () {
      final filter = Nip50.createSearchFilter(
        query: 'nostr dart',
        kinds: [1],
        limit: 20,
      );
      expect(filter['search'], 'nostr dart');
      expect(filter['kinds'], [1]);
      expect(filter['limit'], 20);
    });

    test('search text notes', () {
      final filter = Nip50.searchTextNotes('hello world');
      expect(filter['search'], 'hello world');
      expect(filter['kinds'], [1]);
    });
  });

  // ==========================================================
  // NIP-51: Lists
  // ==========================================================
  group('NIP-51 Lists', () {
    test('create and parse mute list', () {
      final event = Nip51.createMuteList(
        privateKey: kp.privateKey,
        pubkeys: ['a' * 64],
        hashtags: ['spam'],
      );
      expect(event.kind, EventKind.muteList);
      expect(Nip51.parsePubkeys(event), ['a' * 64]);
      expect(Nip51.parseHashtags(event), ['spam']);
    });

    test('create bookmark list', () {
      final event = Nip51.createBookmarkList(
        privateKey: kp.privateKey,
        eventIds: ['a' * 64],
        urls: ['https://example.com'],
      );
      expect(event.kind, EventKind.bookmarkList);
      expect(Nip51.parseEventIds(event), ['a' * 64]);
    });

    test('create follow set', () {
      final event = Nip51.createFollowSet(
        privateKey: kp.privateKey,
        identifier: 'close-friends',
        title: 'Close Friends',
        pubkeys: ['a' * 64, 'b' * 64],
      );
      expect(event.kind, EventKind.followSets);
      expect(event.dTag, 'close-friends');
      expect(Nip51.getTitle(event), 'Close Friends');
    });

    test('create relay set', () {
      final event = Nip51.createRelaySet(
        privateKey: kp.privateKey,
        identifier: 'fast-relays',
        title: 'Fast Relays',
        relayUrls: ['wss://relay1.com', 'wss://relay2.com'],
      );
      expect(event.kind, EventKind.relaySets);
      expect(Nip51.parseRelayUrls(event), [
        'wss://relay1.com',
        'wss://relay2.com',
      ]);
    });
  });

  // ==========================================================
  // NIP-52: Calendar Events
  // ==========================================================
  group('NIP-52 Calendar Events', () {
    test('create and parse date event', () {
      final event = Nip52.createDateEvent(
        privateKey: kp.privateKey,
        identifier: 'meetup-1',
        title: 'Nostr Meetup',
        startDate: '2024-06-15',
        location: 'Tokyo',
      );
      expect(event.kind, EventKind.dateCalendarEvent);

      final data = Nip52.parseCalendarEvent(event);
      expect(data.title, 'Nostr Meetup');
      expect(data.start, '2024-06-15');
      expect(data.location, 'Tokyo');
    });

    test('create RSVP', () {
      final event = Nip52.createRsvp(
        privateKey: kp.privateKey,
        identifier: 'rsvp-1',
        calendarEventCoordinate: '31922:${kp.publicKey}:meetup',
        status: RsvpStatus.accepted,
      );
      expect(event.kind, EventKind.calendarRsvp);
    });
  });

  // ==========================================================
  // NIP-53: Live Activities
  // ==========================================================
  group('NIP-53 Live Activities', () {
    test('create and parse live event', () {
      final event = Nip53.createLiveEvent(
        privateKey: kp.privateKey,
        identifier: 'stream-1',
        title: 'Live Coding',
        status: LiveStatus.live,
        streaming: 'https://stream.example.com/live',
      );
      expect(event.kind, EventKind.liveEvent);

      final data = Nip53.parseLiveEvent(event);
      expect(data.title, 'Live Coding');
      expect(data.status, LiveStatus.live);
      expect(data.streaming, 'https://stream.example.com/live');
    });
  });

  // ==========================================================
  // NIP-54: Wiki
  // ==========================================================
  group('NIP-54 Wiki', () {
    test('create wiki article', () {
      final event = Nip54.createArticle(
        privateKey: kp.privateKey,
        topic: 'nostr',
        content: 'Nostr is a simple, open protocol...',
        title: 'Nostr Protocol',
      );
      expect(event.kind, EventKind.wikiArticle);
      expect(Nip54.getTopic(event), 'nostr');
      expect(Nip54.getTitle(event), 'Nostr Protocol');
    });
  });

  // ==========================================================
  // NIP-56: Reporting
  // ==========================================================
  group('NIP-56 Reporting', () {
    test('report event', () {
      final event = Nip56.reportEvent(
        privateKey: kp.privateKey,
        eventId: 'a' * 64,
        eventPubkey: kp2.publicKey,
        reason: Nip56.reasonSpam,
        content: 'This is spam',
      );
      expect(event.kind, EventKind.report);

      final data = Nip56.parseReport(event);
      expect(data.reportedEventId, 'a' * 64);
      expect(data.reason, Nip56.reasonSpam);
    });

    test('report user', () {
      final event = Nip56.reportUser(
        privateKey: kp.privateKey,
        pubkey: kp2.publicKey,
        reason: Nip56.reasonImpersonation,
        content: 'Impersonating someone',
      );
      expect(event.kind, EventKind.report);
      final data = Nip56.parseReport(event);
      expect(data.reportedPubkey, kp2.publicKey);
    });
  });

  // ==========================================================
  // NIP-57: Zaps
  // ==========================================================
  group('NIP-57 Lightning Zaps', () {
    test('create zap request', () {
      final zapReq = Nip57.createZapRequest(
        privateKey: kp.privateKey,
        recipientPubkey: kp2.publicKey,
        amountMillisats: 21000,
        relays: ['wss://relay.example.com'],
        content: 'Great post!',
      );
      expect(zapReq.kind, EventKind.zapRequest);
      expect(zapReq.getFirstTagValue('p'), kp2.publicKey);
      expect(zapReq.getFirstTagValue('amount'), '21000');
    });
  });

  // ==========================================================
  // NIP-58: Badges
  // ==========================================================
  group('NIP-58 Badges', () {
    test('create and parse badge definition', () {
      final event = Nip58.createBadgeDefinition(
        privateKey: kp.privateKey,
        identifier: 'early-adopter',
        name: 'Early Adopter',
        description: 'Joined before 2024',
        image: 'https://example.com/badge.png',
      );
      expect(event.kind, EventKind.badgeDefinition);

      final badge = Nip58.parseBadgeDefinition(event);
      expect(badge.identifier, 'early-adopter');
      expect(badge.name, 'Early Adopter');
      expect(badge.description, 'Joined before 2024');
    });

    test('create badge award', () {
      final event = Nip58.createBadgeAward(
        privateKey: kp.privateKey,
        badgeCoordinate: '30009:${kp.publicKey}:early-adopter',
        awardedPubkeys: [kp2.publicKey],
      );
      expect(event.kind, EventKind.badgeAward);
    });
  });

  // ==========================================================
  // NIP-59: Gift Wrap
  // ==========================================================
  group('NIP-59 Gift Wrap', () {
    test('wrap and unwrap round-trip', () {
      final rumor = Event.unsigned(
        kind: 14,
        content: 'Secret message',
        pubkey: kp.publicKey,
      );

      final giftWrap = Nip59.createGiftWrap(
        senderPrivateKey: kp.privateKey,
        recipientPubkey: kp2.publicKey,
        rumor: rumor,
      );
      expect(giftWrap.kind, EventKind.giftWrap);

      final unwrapped = Nip59.unwrapGiftWrap(
        recipientPrivateKey: kp2.privateKey,
        giftWrap: giftWrap,
      );
      expect(unwrapped.content, 'Secret message');
      expect(unwrapped.kind, 14);
    });

    test('gift wrap uses random one-time key', () {
      final rumor = Event.unsigned(
        kind: 14,
        content: 'test',
        pubkey: kp.publicKey,
      );

      final gw1 = Nip59.createGiftWrap(
        senderPrivateKey: kp.privateKey,
        recipientPubkey: kp2.publicKey,
        rumor: rumor,
      );
      final gw2 = Nip59.createGiftWrap(
        senderPrivateKey: kp.privateKey,
        recipientPubkey: kp2.publicKey,
        rumor: rumor,
      );
      // Different one-time keys → different pubkeys on the gift wrap
      expect(gw1.pubkey, isNot(gw2.pubkey));
    });

    test('create seal', () {
      final rumor = Event.unsigned(
        kind: 14,
        content: 'Sealed',
        pubkey: kp.publicKey,
      );
      final seal = Nip59.createSeal(
        senderPrivateKey: kp.privateKey,
        recipientPubkey: kp2.publicKey,
        rumor: rumor,
      );
      expect(seal.kind, EventKind.seal);
    });
  });

  // ==========================================================
  // NIP-62: Vanish Request
  // ==========================================================
  group('NIP-62 Request to Vanish', () {
    test('create vanish request', () {
      final event = Nip62.createVanishRequest(
        privateKey: kp.privateKey,
        reason: 'Leaving nostr',
        relayUrls: ['wss://relay1.com', 'wss://relay2.com'],
      );
      expect(event.kind, Nip62.vanishKind);
    });
  });

  // ==========================================================
  // NIP-64: Chess
  // ==========================================================
  group('NIP-64 Chess', () {
    test('create chess game event', () {
      final event = Nip64.createChessGame(
        privateKey: kp.privateKey,
        pgn: '1. e4 e5 2. Nf3 Nc6',
        opponentPubkey: kp2.publicKey,
      );
      expect(event.kind, EventKind.chess);
      expect(event.content, '1. e4 e5 2. Nf3 Nc6');
    });
  });

  // ==========================================================
  // NIP-65: Relay List Metadata
  // ==========================================================
  group('NIP-65 Relay List Metadata', () {
    test('create and parse relay list', () {
      final event = Nip65.createRelayList(
        privateKey: kp.privateKey,
        relays: [
          RelayListEntry(url: 'wss://relay1.com'),
          RelayListEntry(url: 'wss://relay2.com', marker: 'read'),
          RelayListEntry(url: 'wss://relay3.com', marker: 'write'),
        ],
      );
      expect(event.kind, EventKind.relayListMetadata);

      final parsed = Nip65.parseRelayList(event);
      expect(parsed.length, 3);
      expect(Nip65.getReadRelays(parsed), contains('wss://relay1.com'));
      expect(Nip65.getReadRelays(parsed), contains('wss://relay2.com'));
      expect(Nip65.getWriteRelays(parsed), contains('wss://relay1.com'));
      expect(Nip65.getWriteRelays(parsed), contains('wss://relay3.com'));
    });
  });

  // ==========================================================
  // NIP-68: Pictures
  // ==========================================================
  group('NIP-68 Picture-first Feeds', () {
    test('create picture event', () {
      final event = Nip68.createPicture(
        privateKey: kp.privateKey,
        content: 'My cat',
        imageUrls: ['https://example.com/cat.jpg'],
        hashtags: ['cat'],
      );
      expect(event.kind, EventKind.picture);
      expect(Nip68.getImageUrls(event), ['https://example.com/cat.jpg']);
    });
  });

  // ==========================================================
  // NIP-70: Protected Events
  // ==========================================================
  group('NIP-70 Protected Events', () {
    test('create and detect protected tag', () {
      final tag = Nip70.createTag();
      expect(tag, ['-']);

      final event = Event.sign(
        kind: 1,
        content: 'protected',
        tags: [tag],
        privateKey: kp.privateKey,
      );
      expect(Nip70.isProtected(event), isTrue);
    });

    test('non-protected event', () {
      final event = Event.sign(kind: 1, content: '', privateKey: kp.privateKey);
      expect(Nip70.isProtected(event), isFalse);
    });
  });

  // ==========================================================
  // NIP-71: Video Events
  // ==========================================================
  group('NIP-71 Video Events', () {
    test('create and parse video event', () {
      final event = Nip71.createVideoEvent(
        privateKey: kp.privateKey,
        identifier: 'vid-1',
        title: 'My Video',
        url: 'https://example.com/video.mp4',
        summary: 'A cool video',
        duration: 120,
      );
      expect(event.kind, EventKind.videoEvent);

      final data = Nip71.parseVideo(event);
      expect(data.title, 'My Video');
      expect(data.url, 'https://example.com/video.mp4');
      expect(data.duration, 120);
    });
  });

  // ==========================================================
  // NIP-72: Moderated Communities
  // ==========================================================
  group('NIP-72 Moderated Communities', () {
    test('create community', () {
      final event = Nip72.createCommunity(
        privateKey: kp.privateKey,
        identifier: 'nostr-dev',
        description: 'Nostr developers',
        moderators: [kp2.publicKey],
      );
      expect(event.kind, EventKind.communityDefinition);
      expect(Nip72.getModerators(event), [kp2.publicKey]);
    });
  });

  // ==========================================================
  // NIP-75: Zap Goals
  // ==========================================================
  group('NIP-75 Zap Goals', () {
    test('create and parse zap goal', () {
      final event = Nip75.createZapGoal(
        privateKey: kp.privateKey,
        content: 'Fund my project',
        amountMillisats: 1000000,
      );
      expect(event.kind, EventKind.zapGoal);

      final data = Nip75.parseZapGoal(event);
      expect(data, isNotNull);
      expect(data!.description, 'Fund my project');
      expect(data.amountMillisats, 1000000);
      expect(data.amountSats, 1000);
    });
  });

  // ==========================================================
  // NIP-78: App-specific Data
  // ==========================================================
  group('NIP-78 Application-specific Data', () {
    test('create and get identifier', () {
      final event = Nip78.createAppData(
        privateKey: kp.privateKey,
        identifier: 'my-app-settings',
        content: '{"theme":"dark"}',
      );
      expect(event.kind, EventKind.appSpecificData);
      expect(Nip78.getIdentifier(event), 'my-app-settings');
    });
  });

  // ==========================================================
  // NIP-84: Highlights
  // ==========================================================
  group('NIP-84 Highlights', () {
    test('create highlight', () {
      final event = Nip84.createHighlight(
        privateKey: kp.privateKey,
        highlightedText: 'This is an important quote.',
        sourceUrl: 'https://example.com/article',
      );
      expect(event.kind, EventKind.highlight);
      expect(event.content, 'This is an important quote.');
      expect(Nip84.getSourceUrl(event), 'https://example.com/article');
    });
  });

  // ==========================================================
  // NIP-88: Polls
  // ==========================================================
  group('NIP-88 Polls', () {
    test('create and parse poll', () {
      final event = Nip88.createPoll(
        privateKey: kp.privateKey,
        question: 'Best Nostr client?',
        options: [
          PollOption(index: 0, label: 'Damus'),
          PollOption(index: 1, label: 'Amethyst'),
          PollOption(index: 2, label: 'Primal'),
        ],
      );

      final data = Nip88.parsePoll(event);
      expect(data, isNotNull);
      expect(data!.question, 'Best Nostr client?');
      expect(data.options.length, 3);
      expect(data.options[0].label, 'Damus');
    });

    test('create and parse vote', () {
      final vote = Nip88.createVote(
        privateKey: kp.privateKey,
        pollEventId: 'a' * 64,
        selectedOptions: [1],
      );
      expect(vote.kind, EventKind.pollResponse);

      final selections = Nip88.parseVote(vote);
      expect(selections, [1]);
    });
  });

  // ==========================================================
  // NIP-89: Application Handlers
  // ==========================================================
  group('NIP-89 Application Handlers', () {
    test('create handler info', () {
      final event = Nip89.createHandlerInfo(
        privateKey: kp.privateKey,
        identifier: 'my-app',
        name: 'My Nostr App',
        handledKinds: [1, 30023],
        about: 'A cool app',
      );
      expect(event.kind, EventKind.handlerInformation);
    });
  });

  // ==========================================================
  // NIP-90: Data Vending Machines
  // ==========================================================
  group('NIP-90 Data Vending Machines', () {
    test('create job request', () {
      final event = Nip90.createJobRequest(
        privateKey: kp.privateKey,
        jobKind: Nip90.textGeneration,
        inputs: [JobInput.text('Write a haiku about Nostr')],
        params: {'model': 'gpt-4'},
      );
      expect(event.kind, 5050);
    });

    test('create job result', () {
      final event = Nip90.createJobResult(
        privateKey: kp.privateKey,
        jobRequestEventId: 'a' * 64,
        requesterPubkey: kp2.publicKey,
        resultKind: Nip90.resultKindFor(5050),
        content: 'Relay whispers soft...',
      );
      expect(event.kind, 6050);
    });

    test('create job feedback', () {
      final event = Nip90.createJobFeedback(
        privateKey: kp.privateKey,
        jobRequestEventId: 'a' * 64,
        status: DvmFeedbackStatus.processing,
      );
      expect(event.kind, EventKind.jobFeedback);
    });
  });

  // ==========================================================
  // NIP-92: Media Attachments
  // ==========================================================
  group('NIP-92 Media Attachments', () {
    test('create and parse imeta tags', () {
      final tag = Nip92.createImetaTag(
        MediaAttachment(
          url: 'https://example.com/img.jpg',
          mimeType: 'image/jpeg',
          alt: 'A nice photo',
          hash: 'abc123',
          size: 1024,
        ),
      );
      expect(tag[0], 'imeta');

      final event = Event.sign(
        kind: 1,
        content: 'Check out this photo',
        tags: [tag],
        privateKey: kp.privateKey,
      );
      final attachments = Nip92.parseAttachments(event);
      expect(attachments.length, 1);
      expect(attachments[0].url, 'https://example.com/img.jpg');
      expect(attachments[0].mimeType, 'image/jpeg');
    });
  });

  // ==========================================================
  // NIP-94: File Metadata
  // ==========================================================
  group('NIP-94 File Metadata', () {
    test('create and parse file metadata', () {
      final event = Nip94.createFileMetadata(
        privateKey: kp.privateKey,
        url: 'https://example.com/doc.pdf',
        mimeType: 'application/pdf',
        description: 'My document',
        size: 52428,
        hash: 'sha256hash',
      );
      expect(event.kind, EventKind.fileMetadata);

      final meta = Nip94.parseFileMetadata(event);
      expect(meta, isNotNull);
      expect(meta!.url, 'https://example.com/doc.pdf');
      expect(meta.mimeType, 'application/pdf');
      expect(meta.size, 52428);
    });
  });

  // ==========================================================
  // NIP-98: HTTP Auth
  // ==========================================================
  group('NIP-98 HTTP Auth', () {
    test('create auth event and header', () {
      final authEvent = Nip98.createAuthEvent(
        privateKey: kp.privateKey,
        url: 'https://api.example.com/upload',
        method: 'POST',
      );
      expect(authEvent.kind, EventKind.httpAuth);
      expect(authEvent.getFirstTagValue('u'), 'https://api.example.com/upload');
      expect(authEvent.getFirstTagValue('method'), 'POST');

      final header = Nip98.createAuthHeader(authEvent);
      expect(header.startsWith('Nostr '), isTrue);

      final parsed = Nip98.parseAuthHeader(header);
      expect(parsed, isNotNull);
      expect(parsed!.id, authEvent.id);
    });

    test('validate auth event', () {
      final authEvent = Nip98.createAuthEvent(
        privateKey: kp.privateKey,
        url: 'https://api.example.com/upload',
        method: 'POST',
      );
      expect(
        Nip98.validate(
          authEvent,
          expectedUrl: 'https://api.example.com/upload',
          expectedMethod: 'POST',
        ),
        isTrue,
      );
    });

    test('reject invalid auth (wrong URL)', () {
      final authEvent = Nip98.createAuthEvent(
        privateKey: kp.privateKey,
        url: 'https://api.example.com/upload',
        method: 'POST',
      );
      expect(
        Nip98.validate(
          authEvent,
          expectedUrl: 'https://evil.example.com/upload',
          expectedMethod: 'POST',
        ),
        isFalse,
      );
    });
  });

  // ==========================================================
  // NIP-99: Classified Listings
  // ==========================================================
  group('NIP-99 Classified Listings', () {
    test('create and parse listing', () {
      final event = Nip99.createListing(
        privateKey: kp.privateKey,
        identifier: 'laptop-1',
        title: 'Used Laptop',
        content: 'Great condition ThinkPad',
        price: '500',
        currency: 'USD',
        location: 'Tokyo',
      );
      expect(event.kind, EventKind.classifiedListing);

      final data = Nip99.parseListing(event);
      expect(data.title, 'Used Laptop');
      expect(data.price, '500');
      expect(data.currency, 'USD');
      expect(data.location, 'Tokyo');
    });
  });
}
