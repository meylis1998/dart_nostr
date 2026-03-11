/// Comprehensive event kind constants for all Nostr NIPs.
///
/// Event kinds define the type and behavior of Nostr events. This class
/// provides constants for every standardized event kind across all NIPs.
abstract final class EventKind {
  // ============================================================
  // NIP-01: Core Protocol
  // ============================================================

  /// User metadata (NIP-01). Replaceable.
  static const int metadata = 0;

  /// Short text note (NIP-01). Regular.
  static const int textNote = 1;

  /// Recommend relay (deprecated).
  static const int recommendRelay = 2;

  /// Follow list / contacts (NIP-02). Replaceable.
  static const int followList = 3;

  // ============================================================
  // NIP-04: Encrypted Direct Messages (deprecated, use NIP-17)
  // ============================================================

  /// Encrypted direct message (NIP-04). Regular.
  static const int encryptedDirectMessage = 4;

  // ============================================================
  // NIP-09: Event Deletion
  // ============================================================

  /// Event deletion request (NIP-09). Regular.
  static const int eventDeletion = 5;

  // ============================================================
  // NIP-18: Reposts
  // ============================================================

  /// Repost of a kind 1 note (NIP-18). Regular.
  static const int repost = 6;

  // ============================================================
  // NIP-25: Reactions
  // ============================================================

  /// Reaction (NIP-25). Regular.
  static const int reaction = 7;

  // ============================================================
  // NIP-58: Badges
  // ============================================================

  /// Badge award (NIP-58). Regular.
  static const int badgeAward = 8;

  // ============================================================
  // NIP-29: Relay-based Groups
  // ============================================================

  /// Group chat message (NIP-29).
  static const int groupChatMessage = 9;

  /// Group chat threaded reply (NIP-29).
  static const int groupChatThreadedReply = 10;

  /// Group thread (NIP-29).
  static const int groupThread = 11;

  /// Group thread reply (NIP-29).
  static const int groupThreadReply = 12;

  // ============================================================
  // NIP-59: Gift Wrap
  // ============================================================

  /// Seal (NIP-59). Regular.
  static const int seal = 13;

  // ============================================================
  // NIP-17: Private Direct Messages
  // ============================================================

  /// Direct message (NIP-17). Regular.
  static const int directMessage = 14;

  // ============================================================
  // NIP-18: Generic Repost
  // ============================================================

  /// Generic repost (NIP-18). Regular.
  static const int genericRepost = 16;

  // ============================================================
  // NIP-25: Reactions
  // ============================================================

  /// Reaction to a website (NIP-25).
  static const int websiteReaction = 17;

  // ============================================================
  // NIP-68: Picture-first Feeds
  // ============================================================

  /// Picture (NIP-68). Regular.
  static const int picture = 20;

  // ============================================================
  // NIP-A4: Public Messages
  // ============================================================

  /// Public message (NIP-A4). Regular.
  static const int publicMessage = 24;

  // ============================================================
  // NIP-22: Comment
  // ============================================================

  /// Comment (NIP-22). Regular.
  static const int comment = 1111;

  // ============================================================
  // NIP-28: Public Chat
  // ============================================================

  /// Channel creation (NIP-28). Regular.
  static const int channelCreation = 40;

  /// Channel metadata (NIP-28). Regular.
  static const int channelMetadata = 41;

  /// Channel message (NIP-28). Regular.
  static const int channelMessage = 42;

  /// Channel hide message (NIP-28). Regular.
  static const int channelHideMessage = 43;

  /// Channel mute user (NIP-28). Regular.
  static const int channelMuteUser = 44;

  // ============================================================
  // NIP-64: Chess (PGN)
  // ============================================================

  /// Chess game (PGN) (NIP-64). Regular.
  static const int chess = 64;

  // ============================================================
  // NIP-15: Nostr Marketplace
  // ============================================================

  /// Bid (NIP-15).
  static const int bid = 1021;

  /// Bid confirmation (NIP-15).
  static const int bidConfirmation = 1022;

  // ============================================================
  // NIP-34: Git Stuff
  // ============================================================

  /// Merge request (NIP-34).
  static const int mergeRequest = 818;

  /// Patch (NIP-34).
  static const int patch = 1617;

  /// Issue (NIP-34).
  static const int issue = 1621;

  /// Reply to issue/PR (NIP-34).
  static const int issueReply = 1622;

  /// Status open (NIP-34).
  static const int statusOpen = 1630;

  /// Status applied/closed (NIP-34).
  static const int statusApplied = 1631;

  /// Status closed (NIP-34).
  static const int statusClosed = 1632;

  /// Status draft (NIP-34).
  static const int statusDraft = 1633;

  /// Problem tracker (NIP-34).
  static const int problemTracker = 1971;

  /// Repository announcement (NIP-34). Addressable.
  static const int repositoryAnnouncement = 30617;

  // ============================================================
  // NIP-EE: MLS Messaging
  // ============================================================

  /// MLS KeyPackage (NIP-EE).
  static const int mlsKeyPackage = 443;

  /// MLS Welcome (NIP-EE).
  static const int mlsWelcome = 444;

  /// MLS Group message (NIP-EE).
  static const int mlsGroupMessage = 445;

  // ============================================================
  // NIP-B7: Blossom
  // ============================================================

  /// Blossom server list (NIP-B7). Replaceable.
  static const int blossomServerList = 10063;

  // ============================================================
  // NIP-03: OpenTimestamps
  // ============================================================

  /// OpenTimestamps attestation (NIP-03). Regular.
  static const int openTimestamps = 1040;

  // ============================================================
  // NIP-59: Gift Wrap
  // ============================================================

  /// Gift wrap (NIP-59). Regular.
  static const int giftWrap = 1059;

  // ============================================================
  // NIP-94: File Metadata
  // ============================================================

  /// File metadata (NIP-94). Regular.
  static const int fileMetadata = 1063;

  // ============================================================
  // NIP-88: Polls
  // ============================================================

  /// Poll event (NIP-88). Regular.
  static const int poll = 1068;

  /// Poll response/vote (NIP-88). Regular.
  static const int pollResponse = 1018;

  // ============================================================
  // NIP-53: Live Activities
  // ============================================================

  /// Live chat message (NIP-53). Regular.
  static const int liveChatMessage = 1311;

  // ============================================================
  // NIP-56: Reporting
  // ============================================================

  /// Report (NIP-56). Regular.
  static const int report = 1984;

  // ============================================================
  // NIP-32: Labeling
  // ============================================================

  /// Label (NIP-32). Regular.
  static const int label = 1985;

  /// Relay reviews (NIP-32). Regular.
  static const int relayReview = 1986;

  // ============================================================
  // NIP-35: Torrents
  // ============================================================

  /// Torrent (NIP-35). Regular.
  static const int torrent = 2003;

  /// Torrent comment (NIP-35). Regular.
  static const int torrentComment = 2004;

  // ============================================================
  // NIP-72: Moderated Communities
  // ============================================================

  /// Community post approval (NIP-72). Regular.
  static const int communityPostApproval = 4550;

  // ============================================================
  // NIP-90: Data Vending Machines
  // ============================================================

  /// Job request range start (NIP-90).
  static const int jobRequestStart = 5000;

  /// Job request range end (NIP-90).
  static const int jobRequestEnd = 5999;

  /// Job result range start (NIP-90).
  static const int jobResultStart = 6000;

  /// Job result range end (NIP-90).
  static const int jobResultEnd = 6999;

  /// Job feedback (NIP-90). Regular.
  static const int jobFeedback = 7000;

  // ============================================================
  // NIP-61: Nutzaps
  // ============================================================

  /// Cashu token event (NIP-60).
  static const int cashuTokenEvent = 7375;

  /// Cashu spending history (NIP-60).
  static const int cashuSpendingHistory = 7376;

  // ============================================================
  // NIP-29: Group Admin Events
  // ============================================================

  /// Group admin event range start (NIP-29).
  static const int groupAdminStart = 9000;

  /// Group admin event range end (NIP-29).
  static const int groupAdminEnd = 9030;

  // ============================================================
  // NIP-75: Zap Goals
  // ============================================================

  /// Zap goal (NIP-75). Regular.
  static const int zapGoal = 9041;

  // ============================================================
  // NIP-57: Lightning Zaps
  // ============================================================

  /// Zap request (NIP-57). Regular.
  static const int zapRequest = 9734;

  /// Zap receipt (NIP-57). Regular.
  static const int zapReceipt = 9735;

  // ============================================================
  // NIP-84: Highlights
  // ============================================================

  /// Highlight (NIP-84). Regular.
  static const int highlight = 9802;

  // ============================================================
  // NIP-51: Lists (Replaceable: 10000-19999)
  // ============================================================

  /// Mute list (NIP-51). Replaceable.
  static const int muteList = 10000;

  /// Pin list (NIP-51). Replaceable.
  static const int pinList = 10001;

  /// Relay list metadata (NIP-65). Replaceable.
  static const int relayListMetadata = 10002;

  /// Bookmark list (NIP-51). Replaceable.
  static const int bookmarkList = 10003;

  /// Communities list (NIP-51). Replaceable.
  static const int communitiesList = 10004;

  /// Public chats list (NIP-51). Replaceable.
  static const int publicChatsList = 10005;

  /// Blocked relays list (NIP-51). Replaceable.
  static const int blockedRelaysList = 10006;

  /// Search relays list (NIP-51). Replaceable.
  static const int searchRelaysList = 10007;

  /// User groups list (NIP-51). Replaceable.
  static const int userGroupsList = 10009;

  /// Interests list (NIP-51). Replaceable.
  static const int interestsList = 10015;

  /// User emoji list (NIP-51). Replaceable.
  static const int userEmojiList = 10030;

  /// DM relays list (NIP-17). Replaceable.
  static const int dmRelaysList = 10050;

  /// User server list (NIP-96). Replaceable.
  static const int userServerList = 10096;

  // ============================================================
  // NIP-47: Nostr Wallet Connect
  // ============================================================

  /// Wallet info (NIP-47). Replaceable.
  static const int walletInfo = 13194;

  // ============================================================
  // NIP-60: Cashu Wallet
  // ============================================================

  /// Cashu wallet (NIP-60). Replaceable.
  static const int cashuWallet = 17375;

  // ============================================================
  // Ephemeral Events (20000-29999)
  // ============================================================

  /// Nostr Connect request (NIP-46). Ephemeral.
  static const int nostrConnectRequest = 24133;

  /// Client authentication (NIP-42). Ephemeral.
  static const int clientAuth = 22242;

  /// Wallet request (NIP-47). Ephemeral.
  static const int walletRequest = 23194;

  /// Wallet response (NIP-47). Ephemeral.
  static const int walletResponse = 23195;

  /// Nostr Connect response (NIP-46). Ephemeral.
  static const int nostrConnectResponse = 24134;

  /// Blobs stored on mediaservers (NIP-B7). Ephemeral.
  static const int blobsStored = 24242;

  /// HTTP Auth (NIP-98). Ephemeral.
  static const int httpAuth = 27235;

  // ============================================================
  // NIP-51: Lists (Addressable: 30000-39999)
  // ============================================================

  /// Follow sets (NIP-51). Addressable.
  static const int followSets = 30000;

  /// Generic lists (NIP-51). Addressable.
  static const int genericList = 30001;

  /// Relay sets (NIP-51). Addressable.
  static const int relaySets = 30002;

  /// Bookmark sets (NIP-51). Addressable.
  static const int bookmarkSets = 30003;

  /// Curation sets (NIP-51). Addressable.
  static const int curationSets = 30004;

  /// Video sets (NIP-51). Addressable.
  static const int videoSets = 30005;

  // ============================================================
  // NIP-58: Badges
  // ============================================================

  /// Profile badges (NIP-58). Addressable.
  static const int profileBadges = 30008;

  /// Badge definition (NIP-58). Addressable.
  static const int badgeDefinition = 30009;

  // ============================================================
  // NIP-51: More Lists
  // ============================================================

  /// Interest sets (NIP-51). Addressable.
  static const int interestSets = 30015;

  // ============================================================
  // NIP-15: Nostr Marketplace
  // ============================================================

  /// Stall (NIP-15). Addressable.
  static const int stall = 30017;

  /// Product (NIP-15). Addressable.
  static const int product = 30018;

  /// Marketplace UI/UX (NIP-15). Addressable.
  static const int marketplaceUi = 30019;

  // ============================================================
  // NIP-23: Long-form Content
  // ============================================================

  /// Long-form content (NIP-23). Addressable.
  static const int longFormContent = 30023;

  /// Draft long-form content (NIP-23). Addressable.
  static const int draftLongFormContent = 30024;

  // ============================================================
  // NIP-51: Custom Emoji Sets
  // ============================================================

  /// Custom emoji sets (NIP-51). Addressable.
  static const int customEmojiSets = 30030;

  // ============================================================
  // NIP-54: Wiki
  // ============================================================

  /// Wiki article (NIP-54). Addressable.
  static const int wikiArticle = 30818;

  // ============================================================
  // NIP-51: Release Artifact Sets
  // ============================================================

  /// Release artifact sets (NIP-51). Addressable.
  static const int releaseArtifactSets = 30063;

  // ============================================================
  // NIP-78: Application-specific Data
  // ============================================================

  /// Application-specific data (NIP-78). Addressable.
  static const int appSpecificData = 30078;

  // ============================================================
  // NIP-53: Live Activities
  // ============================================================

  /// Live event (NIP-53). Addressable.
  static const int liveEvent = 30311;

  // ============================================================
  // NIP-38: User Statuses
  // ============================================================

  /// User status (NIP-38). Addressable.
  static const int userStatus = 30315;

  // ============================================================
  // NIP-99: Classified Listings
  // ============================================================

  /// Classified listing (NIP-99). Addressable.
  static const int classifiedListing = 30402;

  /// Draft classified listing (NIP-99). Addressable.
  static const int draftClassifiedListing = 30403;

  // ============================================================
  // NIP-51: Link/Feed Sets
  // ============================================================

  /// Link set (NIP-51). Addressable.
  static const int linkSet = 31388;

  /// Feed (NIP-51). Addressable.
  static const int feed = 31890;

  // ============================================================
  // NIP-52: Calendar Events
  // ============================================================

  /// Date-based calendar event (NIP-52). Addressable.
  static const int dateCalendarEvent = 31922;

  /// Time-based calendar event (NIP-52). Addressable.
  static const int timeCalendarEvent = 31923;

  /// Calendar (NIP-52). Addressable.
  static const int calendar = 31924;

  /// Calendar event RSVP (NIP-52). Addressable.
  static const int calendarRsvp = 31925;

  // ============================================================
  // NIP-89: Recommended Application Handlers
  // ============================================================

  /// Handler recommendation (NIP-89). Addressable.
  static const int handlerRecommendation = 31989;

  /// Handler information (NIP-89). Addressable.
  static const int handlerInformation = 31990;

  // ============================================================
  // NIP-71: Video Events
  // ============================================================

  /// Video event (NIP-71). Addressable.
  static const int videoEvent = 34235;

  /// Short-form portrait video event (NIP-71). Addressable.
  static const int shortVideo = 34236;

  // ============================================================
  // NIP-72: Moderated Communities
  // ============================================================

  /// Community definition (NIP-72). Addressable.
  static const int communityDefinition = 34550;

  // ============================================================
  // NIP-60: Cashu Wallet (Addressable)
  // ============================================================

  /// Cashu token (NIP-60). Addressable.
  static const int cashuToken = 37375;

  // ============================================================
  // NIP-69: Peer-to-peer Orders
  // ============================================================

  /// Peer-to-peer order (NIP-69).
  static const int p2pOrder = 38383;

  // ============================================================
  // NIP-29: Relay-based Groups (Metadata)
  // ============================================================

  /// Group metadata range start (NIP-29).
  static const int groupMetadataStart = 39000;

  /// Group metadata range end (NIP-29).
  static const int groupMetadataEnd = 39009;

  // ============================================================
  // NIP-A0: Voice Messages
  // ============================================================

  /// Voice message (NIP-A0). Regular.
  static const int voiceMessage = 1222;

  /// Voice reply (NIP-A0). Regular.
  static const int voiceReply = 1244;

  // ============================================================
  // NIP-C0: Code Snippets
  // ============================================================

  /// Code snippet (NIP-C0). Regular.
  static const int codeSnippet = 1337;

  // ============================================================
  // NIP-61: Nutzaps
  // ============================================================

  /// Nutzap (NIP-61). Regular.
  static const int nutzapEvent = 9321;

  // ============================================================
  // NIP-43: Relay Access Metadata
  // ============================================================

  /// Add user (NIP-43). Regular.
  static const int relayAddUser = 8000;

  /// Remove user (NIP-43). Regular.
  static const int relayRemoveUser = 8001;

  // ============================================================
  // NIP-EE: MLS KeyPackage Relays
  // ============================================================

  /// KeyPackage relays (NIP-EE). Replaceable.
  static const int mlsKeyPackageRelays = 10051;

  // ============================================================
  // NIP-66: Relay Discovery
  // ============================================================

  /// Monitor announcement (NIP-66). Replaceable.
  static const int monitorAnnouncement = 10166;

  // ============================================================
  // NIP-43: Relay Membership
  // ============================================================

  /// Relay membership list (NIP-43). Replaceable.
  static const int relayMembershipList = 13534;

  // ============================================================
  // NIP-43: Relay Access Requests (Ephemeral)
  // ============================================================

  /// Join request (NIP-43). Ephemeral.
  static const int relayJoinRequest = 28934;

  /// Invite response (NIP-43). Ephemeral.
  static const int relayInviteResponse = 28935;

  /// Leave request (NIP-43). Ephemeral.
  static const int relayLeaveRequest = 28936;

  // ============================================================
  // NIP-66: Relay Discovery (Addressable)
  // ============================================================

  /// Relay discovery (NIP-66). Addressable.
  static const int relayDiscovery = 30166;

  // ============================================================
  // NIP-85: Trusted Assertions
  // ============================================================

  /// User assertion (NIP-85). Addressable.
  static const int userAssertion = 30382;

  /// Event assertion (NIP-85). Addressable.
  static const int eventAssertion = 30383;

  /// Addressable event assertion (NIP-85). Addressable.
  static const int addressableAssertion = 30384;

  /// External ID assertion (NIP-85). Addressable.
  static const int externalIdAssertion = 30385;

  // ============================================================
  // NIP-87: Ecash Mint Discoverability
  // ============================================================

  /// Mint recommendation (NIP-87). Addressable.
  static const int mintRecommendation = 38000;

  /// Cashu mint announcement (NIP-87). Addressable.
  static const int cashuMintAnnouncement = 38172;

  /// Fedimint announcement (NIP-87). Addressable.
  static const int fedimintAnnouncement = 38173;

  // ============================================================
  // NIP-B0: Web Bookmarks
  // ============================================================

  /// Web bookmark (NIP-B0). Addressable.
  static const int webBookmark = 39701;

  // ============================================================
  // Utility methods
  // ============================================================

  /// Check if a kind is a replaceable event.
  static bool isReplaceable(int kind) =>
      kind == 0 || kind == 3 || (kind >= 10000 && kind < 20000);

  /// Check if a kind is an ephemeral event.
  static bool isEphemeral(int kind) => kind >= 20000 && kind < 30000;

  /// Check if a kind is an addressable/parameterized replaceable event.
  static bool isAddressable(int kind) => kind >= 30000 && kind < 40000;

  /// Check if a kind is a regular event.
  static bool isRegular(int kind) =>
      !isReplaceable(kind) && !isEphemeral(kind) && !isAddressable(kind);

  /// Check if a kind is a job request (NIP-90).
  static bool isJobRequest(int kind) =>
      kind >= jobRequestStart && kind <= jobRequestEnd;

  /// Check if a kind is a job result (NIP-90).
  static bool isJobResult(int kind) =>
      kind >= jobResultStart && kind <= jobResultEnd;

  /// Check if a kind is a group admin event (NIP-29).
  static bool isGroupAdmin(int kind) =>
      kind >= groupAdminStart && kind <= groupAdminEnd;
}
