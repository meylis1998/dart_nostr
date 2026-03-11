/// A comprehensive Dart library implementing all Nostr protocol NIPs.
///
/// ## Quick Start
///
/// ```dart
/// import 'package:nostr_nips/nostr_nips.dart';
///
/// void main() async {
///   // Generate a key pair
///   final keyPair = KeyPair.generate();
///   print('Public key: ${keyPair.publicKey}');
///
///   // Encode as npub
///   final npub = Nip19.npubEncode(keyPair.publicKey);
///   print('npub: $npub');
///
///   // Create and sign a text note
///   final event = Event.sign(
///     kind: EventKind.textNote,
///     content: 'Hello Nostr!',
///     privateKey: keyPair.privateKey,
///   );
///
///   // Connect to a relay and publish
///   final relay = Relay('wss://relay.damus.io');
///   await relay.connect();
///   relay.sendEvent(event);
///
///   // Subscribe to events
///   relay.messages.listen((message) {
///     switch (message) {
///       case EventMessage(:final event):
///         print('Received: ${event.content}');
///       default:
///         break;
///     }
///   });
///
///   relay.subscribe([Filter(kinds: [1], limit: 10)]);
/// }
/// ```
library nostr_nips;

// ============================================================
// Core Protocol (NIP-01)
// ============================================================
export 'src/core/event.dart';
export 'src/core/event_kind.dart';
export 'src/core/filter.dart';
export 'src/core/key_pair.dart';
export 'src/core/exceptions.dart';

// ============================================================
// Cryptography
// ============================================================
export 'src/crypto/signer.dart';
export 'src/crypto/verifier.dart';
export 'src/crypto/nip04.dart';
export 'src/crypto/nip44.dart';
export 'src/crypto/key_derivation.dart';

// ============================================================
// Relay Communication
// ============================================================
export 'src/relay/relay.dart';
export 'src/relay/relay_pool.dart';
export 'src/relay/relay_info.dart';
export 'src/relay/reconnecting_relay.dart';
export 'src/relay/message.dart';

// ============================================================
// Encoding (NIP-19, NIP-21)
// ============================================================
export 'src/encoding/bech32.dart';
export 'src/encoding/tlv.dart';
export 'src/encoding/nip19.dart';
export 'src/encoding/nip21.dart';

// ============================================================
// NIP Implementations
// ============================================================

// NIP-02: Follow List
export 'src/nips/nip02.dart';

// NIP-03: OpenTimestamps
export 'src/nips/nip03.dart';

// NIP-05: DNS Identifiers
export 'src/nips/nip05.dart';

// NIP-09: Event Deletion
export 'src/nips/nip09.dart';

// NIP-10: Text Notes & Threads
export 'src/nips/nip10.dart';

// NIP-13: Proof of Work
export 'src/nips/nip13.dart';

// NIP-14: Subject Tag
export 'src/nips/nip14.dart';

// NIP-15: Marketplace
export 'src/nips/nip15.dart';

// NIP-17: Private Direct Messages
export 'src/nips/nip17.dart';

// NIP-18: Reposts
export 'src/nips/nip18.dart';

// NIP-22: Comment
export 'src/nips/nip22.dart';

// NIP-23: Long-form Content
export 'src/nips/nip23.dart';

// NIP-24: Extra Metadata
export 'src/nips/nip24.dart';

// NIP-25: Reactions
export 'src/nips/nip25.dart';

// NIP-27: Text Note References
export 'src/nips/nip27.dart';

// NIP-28: Public Chat
export 'src/nips/nip28.dart';

// NIP-29: Relay-based Groups
export 'src/nips/nip29.dart';

// NIP-30: Custom Emoji
export 'src/nips/nip30.dart';

// NIP-32: Labeling
export 'src/nips/nip32.dart';

// NIP-34: Git Stuff
export 'src/nips/nip34.dart';

// NIP-35: Torrents
export 'src/nips/nip35.dart';

// NIP-36: Sensitive Content
export 'src/nips/nip36.dart';

// NIP-37: Draft Events
export 'src/nips/nip37.dart';

// NIP-38: User Statuses
export 'src/nips/nip38.dart';

// NIP-39: External Identities
export 'src/nips/nip39.dart';

// NIP-40: Expiration
export 'src/nips/nip40.dart';

// NIP-42: Authentication
export 'src/nips/nip42.dart';

// NIP-45: Counting
export 'src/nips/nip45.dart';

// NIP-46: Remote Signing
export 'src/nips/nip46.dart';

// NIP-47: Wallet Connect
export 'src/nips/nip47.dart';

// NIP-48: Proxy Tags
export 'src/nips/nip48.dart';

// NIP-50: Search
export 'src/nips/nip50.dart';

// NIP-51: Lists
export 'src/nips/nip51.dart';

// NIP-52: Calendar Events
export 'src/nips/nip52.dart';

// NIP-53: Live Activities
export 'src/nips/nip53.dart';

// NIP-54: Wiki
export 'src/nips/nip54.dart';

// NIP-56: Reporting
export 'src/nips/nip56.dart';

// NIP-57: Lightning Zaps
export 'src/nips/nip57.dart';

// NIP-58: Badges
export 'src/nips/nip58.dart';

// NIP-59: Gift Wrap
export 'src/nips/nip59.dart';

// NIP-62: Request to Vanish
export 'src/nips/nip62.dart';

// NIP-64: Chess
export 'src/nips/nip64.dart';

// NIP-65: Relay List Metadata
export 'src/nips/nip65.dart';

// NIP-68: Picture-first Feeds
export 'src/nips/nip68.dart';

// NIP-70: Protected Events
export 'src/nips/nip70.dart';

// NIP-71: Video Events
export 'src/nips/nip71.dart';

// NIP-72: Moderated Communities
export 'src/nips/nip72.dart';

// NIP-75: Zap Goals
export 'src/nips/nip75.dart';

// NIP-78: Application-specific Data
export 'src/nips/nip78.dart';

// NIP-84: Highlights
export 'src/nips/nip84.dart';

// NIP-88: Polls
export 'src/nips/nip88.dart';

// NIP-89: Application Handlers
export 'src/nips/nip89.dart';

// NIP-90: Data Vending Machines
export 'src/nips/nip90.dart';

// NIP-92: Media Attachments
export 'src/nips/nip92.dart';

// NIP-94: File Metadata
export 'src/nips/nip94.dart';

// NIP-98: HTTP Auth
export 'src/nips/nip98.dart';

// NIP-99: Classified Listings
export 'src/nips/nip99.dart';

// ============================================================
// Newly Implemented NIPs (Phase 1-3)
// ============================================================

// NIP-07: Browser Extension Signer Interface
export 'src/nips/nip07.dart';

// NIP-08: Handling Mentions (deprecated)
export 'src/nips/nip08.dart';

// NIP-26: Delegated Event Signing (deprecated)
export 'src/nips/nip26.dart';

// NIP-31: Unknown Event Alt Tags
export 'src/nips/nip31.dart';

// NIP-43: Relay Access Metadata
export 'src/nips/nip43.dart';

// NIP-49: Private Key Encryption (ncryptsec)
export 'src/nips/nip49.dart';

// NIP-55: Android Signer Application
export 'src/nips/nip55.dart';

// NIP-60: Cashu Wallet
export 'src/nips/nip60.dart';

// NIP-61: Nutzaps
export 'src/nips/nip61.dart';

// NIP-66: Relay Discovery
export 'src/nips/nip66.dart';

// NIP-69: Peer-to-peer Orders
export 'src/nips/nip69.dart';

// NIP-73: External Content IDs
export 'src/nips/nip73.dart';

// NIP-77: Negentropy Syncing
export 'src/nips/nip77.dart';

// NIP-7D: Threads
export 'src/nips/nip_7d.dart';

// NIP-85: Trusted Assertions
export 'src/nips/nip85.dart';

// NIP-86: Relay Management API
export 'src/nips/nip86.dart';

// NIP-87: Ecash Mint Discoverability
export 'src/nips/nip87.dart';

// NIP-96: HTTP File Storage (deprecated)
export 'src/nips/nip96.dart';

// NIP-A0: Voice Messages
export 'src/nips/nip_a0.dart';

// NIP-A4: Public Messages
export 'src/nips/nip_a4.dart';

// NIP-B0: Web Bookmarks
export 'src/nips/nip_b0.dart';

// NIP-B7: Blossom
export 'src/nips/nip_b7.dart';

// NIP-BE: BLE Communications
export 'src/nips/nip_be.dart';

// NIP-C0: Code Snippets
export 'src/nips/nip_c0.dart';

// NIP-C7: Chats
export 'src/nips/nip_c7.dart';

// NIP-EE: E2EE Messaging (MLS)
export 'src/nips/nip_ee.dart';
