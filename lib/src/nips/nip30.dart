import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-30: Custom Emoji.
///
/// Allows using custom emojis in events via `emoji` tags
/// with the format `["emoji", shortcode, url]`.
///
/// In content, custom emojis are referenced as `:shortcode:`.
class Nip30 {
  const Nip30._();

  /// Add custom emoji tags to a tag list.
  static List<List<String>> createEmojiTags(Map<String, String> emojis) {
    return emojis.entries.map((e) => ['emoji', e.key, e.value]).toList();
  }

  /// Parse custom emoji definitions from an event.
  static Map<String, String> parseEmojis(Event event) {
    final emojis = <String, String>{};
    for (final tag in event.tags) {
      if (tag.length >= 3 && tag[0] == 'emoji') {
        emojis[tag[1]] = tag[2];
      }
    }
    return emojis;
  }

  /// Find all custom emoji shortcodes used in content.
  static List<String> findEmojiShortcodes(String content) {
    final regex = RegExp(r':([a-zA-Z0-9_]+):');
    return regex.allMatches(content).map((m) => m.group(1)!).toList();
  }

  /// Create a custom emoji set (kind 30030, addressable).
  static Event createEmojiSet({
    required String privateKey,
    required String identifier,
    required String title,
    required Map<String, String> emojis,
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['title', title],
      ...createEmojiTags(emojis),
    ];

    return Event.sign(
      kind: EventKind.customEmojiSets,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }
}
