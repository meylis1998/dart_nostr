import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-34: Git Stuff.
///
/// Defines events for git-related activities: repository announcements
/// (kind 30617), patches (kind 1617), issues (kind 1621), and more.
class Nip34 {
  const Nip34._();

  /// Create a repository announcement.
  static Event createRepository({
    required String privateKey,
    required String identifier,
    required String name,
    String? description,
    String? cloneUrl,
    String? web,
    List<String> maintainers = const [],
    List<String> hashtags = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['name', name],
      if (description != null) ['description', description],
      if (cloneUrl != null) ['clone', cloneUrl],
      if (web != null) ['web', web],
      for (final pk in maintainers) ['p', pk, '', 'maintainer'],
      for (final tag in hashtags) ['t', tag],
    ];

    return Event.sign(
      kind: EventKind.repositoryAnnouncement,
      content: description ?? '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a patch event.
  static Event createPatch({
    required String privateKey,
    required String repoCoordinate,
    required String content,
    String? subject,
    String? commitId,
    String? parentCommit,
  }) {
    final tags = <List<String>>[
      ['a', repoCoordinate],
      if (subject != null) ['subject', subject],
      if (commitId != null) ['commit', commitId],
      if (parentCommit != null) ['parent-commit', parentCommit],
    ];

    return Event.sign(
      kind: EventKind.patch,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create an issue event.
  static Event createIssue({
    required String privateKey,
    required String repoCoordinate,
    required String title,
    required String content,
    List<String> labels = const [],
  }) {
    final tags = <List<String>>[
      ['a', repoCoordinate],
      ['subject', title],
      for (final label in labels) ['t', label],
    ];

    return Event.sign(
      kind: EventKind.issue,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a reply to an issue or patch.
  static Event createReply({
    required String privateKey,
    required String repoCoordinate,
    required String rootEventId,
    required String content,
    String? replyToEventId,
  }) {
    final tags = <List<String>>[
      ['a', repoCoordinate],
      ['e', rootEventId, '', 'root'],
      if (replyToEventId != null) ['e', replyToEventId, '', 'reply'],
    ];

    return Event.sign(
      kind: EventKind.issueReply,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Get the repository coordinate from a git event.
  static String? getRepoCoordinate(Event event) => event.getFirstTagValue('a');
}
