import '../core/event.dart';

/// NIP-08: Handling Mentions (DEPRECATED — use NIP-27 instead).
///
/// Legacy mention system using `#[index]` references in content
/// that resolve to tags at the given index.
@Deprecated('Use NIP-27 nostr: URIs instead')
class Nip08 {
  const Nip08._();

  /// Pattern matching `#[index]` references in content.
  static final RegExp _mentionPattern = RegExp(r'#\[(\d+)\]');

  /// Create an indexed mention string.
  @Deprecated('Use NIP-27 nostr: URIs instead')
  static String createIndexedMention(int tagIndex) => '#[$tagIndex]';

  /// Parse indexed mentions from an event's content.
  ///
  /// Returns a list of [IndexedMention] resolved against the event's tags.
  @Deprecated('Use NIP-27 nostr: URIs instead')
  static List<IndexedMention> parseIndexedMentions(Event event) {
    final mentions = <IndexedMention>[];
    for (final match in _mentionPattern.allMatches(event.content)) {
      final index = int.tryParse(match.group(1)!);
      if (index != null && index < event.tags.length) {
        final tag = event.tags[index];
        mentions.add(
          IndexedMention(
            index: index,
            tag: tag,
            matchStart: match.start,
            matchEnd: match.end,
          ),
        );
      }
    }
    return mentions;
  }

  /// Replace all `#[index]` mentions in content with a custom string.
  @Deprecated('Use NIP-27 nostr: URIs instead')
  static String replaceMentions(
    Event event,
    String Function(int index, List<String> tag) replacer,
  ) {
    return event.content.replaceAllMapped(_mentionPattern, (match) {
      final index = int.tryParse(match.group(1)!);
      if (index != null && index < event.tags.length) {
        return replacer(index, event.tags[index]);
      }
      return match.group(0)!;
    });
  }
}

/// A resolved indexed mention from NIP-08.
class IndexedMention {
  final int index;
  final List<String> tag;
  final int matchStart;
  final int matchEnd;

  const IndexedMention({
    required this.index,
    required this.tag,
    required this.matchStart,
    required this.matchEnd,
  });
}
