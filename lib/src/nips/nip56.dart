import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-56: Reporting.
///
/// Kind 1984 events for reporting content or users for policy violations.
class Nip56 {
  const Nip56._();

  /// Report reason types.
  static const String reasonNudity = 'nudity';
  static const String reasonMalware = 'malware';
  static const String reasonProfanity = 'profanity';
  static const String reasonIllegal = 'illegal';
  static const String reasonSpam = 'spam';
  static const String reasonImpersonation = 'impersonation';
  static const String reasonOther = 'other';

  /// Report an event.
  static Event reportEvent({
    required String privateKey,
    required String eventId,
    required String eventPubkey,
    required String reason,
    String content = '',
  }) {
    return Event.sign(
      kind: EventKind.report,
      content: content,
      tags: [
        ['e', eventId, reason],
        ['p', eventPubkey],
      ],
      privateKey: privateKey,
    );
  }

  /// Report a user/pubkey.
  static Event reportUser({
    required String privateKey,
    required String pubkey,
    required String reason,
    String content = '',
  }) {
    return Event.sign(
      kind: EventKind.report,
      content: content,
      tags: [
        ['p', pubkey, reason],
      ],
      privateKey: privateKey,
    );
  }

  /// Parse report details from a report event.
  static ReportData parseReport(Event event) {
    String? reportedEventId;
    String? reportedPubkey;
    String? reason;

    for (final tag in event.tags) {
      if (tag.length >= 3 && tag[0] == 'e') {
        reportedEventId = tag[1];
        reason = tag[2];
      } else if (tag.length >= 2 && tag[0] == 'p') {
        reportedPubkey = tag[1];
        if (tag.length >= 3 && reason == null) {
          reason = tag[2];
        }
      }
    }

    return ReportData(
      reportedEventId: reportedEventId,
      reportedPubkey: reportedPubkey,
      reason: reason,
      content: event.content,
    );
  }
}

/// Parsed report data.
class ReportData {
  final String? reportedEventId;
  final String? reportedPubkey;
  final String? reason;
  final String content;

  const ReportData({
    this.reportedEventId,
    this.reportedPubkey,
    this.reason,
    required this.content,
  });
}
