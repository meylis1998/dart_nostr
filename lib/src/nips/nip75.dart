import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-75: Zap Goals.
///
/// Kind 9041 events for crowdfunding goals with Lightning zaps.
class Nip75 {
  const Nip75._();

  /// Create a zap goal.
  static Event createZapGoal({
    required String privateKey,
    required String content,
    required int amountMillisats,
    String? relatedEventId,
    String? relatedCoordinate,
    int? closedAt,
  }) {
    final tags = <List<String>>[
      ['amount', amountMillisats.toString()],
      if (relatedEventId != null) ['e', relatedEventId],
      if (relatedCoordinate != null) ['a', relatedCoordinate],
      if (closedAt != null) ['closed_at', closedAt.toString()],
    ];

    return Event.sign(
      kind: EventKind.zapGoal,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse zap goal data.
  static ZapGoalData? parseZapGoal(Event event) {
    if (event.kind != EventKind.zapGoal) return null;
    final amount = event.getFirstTagValue('amount');
    return ZapGoalData(
      description: event.content,
      amountMillisats: amount != null ? int.tryParse(amount) ?? 0 : 0,
      closedAt: int.tryParse(event.getFirstTagValue('closed_at') ?? ''),
    );
  }
}

/// Parsed zap goal data.
class ZapGoalData {
  final String description;
  final int amountMillisats;
  final int? closedAt;

  const ZapGoalData({
    required this.description,
    required this.amountMillisats,
    this.closedAt,
  });

  int get amountSats => amountMillisats ~/ 1000;
}
