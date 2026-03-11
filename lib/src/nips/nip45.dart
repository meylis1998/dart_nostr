import '../core/filter.dart';

/// NIP-45: Counting Results.
///
/// Extends the relay protocol with COUNT messages for efficiently
/// querying the number of events matching a filter.
///
/// Usage: Send `["COUNT", subscriptionId, filter]` and receive
/// `["COUNT", subscriptionId, {"count": N}]`.
///
/// Note: The actual COUNT message sending is handled by [Relay.count()].
/// This class provides filter construction helpers.
class Nip45 {
  const Nip45._();

  /// Create a filter for counting events by a specific author.
  static Filter countByAuthor(String pubkey, {List<int>? kinds}) {
    return Filter(authors: [pubkey], kinds: kinds);
  }

  /// Create a filter for counting followers of a pubkey.
  static Filter countFollowers(String pubkey) {
    return Filter(
      kinds: [3],
      tags: {
        'p': [pubkey],
      },
    );
  }

  /// Create a filter for counting reactions to an event.
  static Filter countReactions(String eventId) {
    return Filter(
      kinds: [7],
      tags: {
        'e': [eventId],
      },
    );
  }

  /// Create a filter for counting reposts of an event.
  static Filter countReposts(String eventId) {
    return Filter(
      kinds: [6, 16],
      tags: {
        'e': [eventId],
      },
    );
  }

  /// Create a filter for counting zaps on an event.
  static Filter countZaps(String eventId) {
    return Filter(
      kinds: [9735],
      tags: {
        'e': [eventId],
      },
    );
  }
}
