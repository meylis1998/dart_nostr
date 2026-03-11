import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-64: Chess (PGN).
///
/// Kind 64 events for chess games using PGN (Portable Game Notation) format.
class Nip64 {
  const Nip64._();

  /// Create a chess game event.
  ///
  /// [pgn] is the game in PGN format.
  static Event createChessGame({
    required String privateKey,
    required String pgn,
    String? opponentPubkey,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      if (opponentPubkey != null) ['p', opponentPubkey],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.chess,
      content: pgn,
      tags: tags,
      privateKey: privateKey,
    );
  }
}
