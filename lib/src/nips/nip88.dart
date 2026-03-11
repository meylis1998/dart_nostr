import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-88: Polls.
///
/// Kind 1068 for poll events with multiple choice options,
/// and kind 1018 for poll responses.
class Nip88 {
  const Nip88._();

  /// Create a poll event.
  static Event createPoll({
    required String privateKey,
    required String question,
    required List<PollOption> options,
    PollType type = PollType.singleChoice,
    int? closedAt,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['poll_type', type == PollType.multipleChoice ? 'multiple' : 'single'],
      for (var i = 0; i < options.length; i++)
        ['option', i.toString(), options[i].label],
      if (closedAt != null) ['closed_at', closedAt.toString()],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.poll,
      content: question,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a poll response/vote.
  static Event createVote({
    required String privateKey,
    required String pollEventId,
    required List<int> selectedOptions,
  }) {
    final tags = <List<String>>[
      ['e', pollEventId],
      for (final option in selectedOptions) ['response', option.toString()],
    ];

    return Event.sign(
      kind: EventKind.pollResponse,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse poll data from a poll event.
  static PollData? parsePoll(Event event) {
    final options = <PollOption>[];
    String? pollType;

    for (final tag in event.tags) {
      if (tag.length >= 3 && tag[0] == 'option') {
        options.add(
          PollOption(index: int.tryParse(tag[1]) ?? 0, label: tag[2]),
        );
      } else if (tag.length >= 2 && tag[0] == 'poll_type') {
        pollType = tag[1];
      }
    }

    return PollData(
      question: event.content,
      options: options,
      type: pollType == 'multiple'
          ? PollType.multipleChoice
          : PollType.singleChoice,
      closedAt: int.tryParse(event.getFirstTagValue('closed_at') ?? ''),
    );
  }

  /// Parse vote selections from a poll response.
  static List<int> parseVote(Event event) {
    return event
        .getTagsByName('response')
        .where((t) => t.length >= 2)
        .map((t) => int.tryParse(t[1]) ?? 0)
        .toList();
  }
}

/// Poll type.
enum PollType { singleChoice, multipleChoice }

/// A poll option.
class PollOption {
  final int index;
  final String label;

  const PollOption({required this.index, required this.label});
}

/// Parsed poll data.
class PollData {
  final String question;
  final List<PollOption> options;
  final PollType type;
  final int? closedAt;

  const PollData({
    required this.question,
    required this.options,
    required this.type,
    this.closedAt,
  });
}
