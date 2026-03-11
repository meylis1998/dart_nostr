import '../core/event.dart';

/// Sealed class representing all relay-to-client message types per NIP-01.
///
/// Use pattern matching to handle different message types:
/// ```dart
/// switch (message) {
///   case EventMessage(:final event):
///     print('Got event: ${event.id}');
///   case OkMessage(:final accepted):
///     print('Event ${accepted ? "accepted" : "rejected"}');
///   case EoseMessage():
///     print('End of stored events');
///   case ClosedMessage(:final message):
///     print('Subscription closed: $message');
///   case NoticeMessage(:final message):
///     print('Notice: $message');
///   case AuthMessage(:final challenge):
///     print('Auth challenge: $challenge');
///   case CountMessage(:final count):
///     print('Count: $count');
/// }
/// ```
sealed class RelayMessage {
  const RelayMessage();

  /// Parse a raw JSON-decoded message from a relay.
  factory RelayMessage.parse(List<dynamic> data) {
    if (data.isEmpty) {
      throw FormatException('Empty relay message');
    }

    final type = data[0] as String;

    switch (type) {
      case 'EVENT':
        if (data.length < 3) {
          throw FormatException('Invalid EVENT message: insufficient fields');
        }
        return EventMessage(
          subscriptionId: data[1] as String,
          event: Event.fromJson(data[2] as Map<String, dynamic>),
        );

      case 'OK':
        if (data.length < 4) {
          throw FormatException('Invalid OK message: insufficient fields');
        }
        return OkMessage(
          eventId: data[1] as String,
          accepted: data[2] as bool,
          message: data[3] as String,
        );

      case 'EOSE':
        if (data.length < 2) {
          throw FormatException('Invalid EOSE message: insufficient fields');
        }
        return EoseMessage(subscriptionId: data[1] as String);

      case 'CLOSED':
        if (data.length < 3) {
          throw FormatException('Invalid CLOSED message: insufficient fields');
        }
        return ClosedMessage(
          subscriptionId: data[1] as String,
          message: data[2] as String,
        );

      case 'NOTICE':
        if (data.length < 2) {
          throw FormatException('Invalid NOTICE message: insufficient fields');
        }
        return NoticeMessage(message: data[1] as String);

      case 'AUTH':
        if (data.length < 2) {
          throw FormatException('Invalid AUTH message: insufficient fields');
        }
        return AuthMessage(challenge: data[1] as String);

      case 'COUNT':
        if (data.length < 3) {
          throw FormatException('Invalid COUNT message: insufficient fields');
        }
        final countData = data[2] as Map<String, dynamic>;
        return CountMessage(
          subscriptionId: data[1] as String,
          count: countData['count'] as int,
          approximate: countData['approximate'] as bool?,
        );

      case 'NEG-MSG':
        if (data.length < 3) {
          throw FormatException('Invalid NEG-MSG message: insufficient fields');
        }
        return NegMsgMessage(
          subscriptionId: data[1] as String,
          message: data[2] as String,
        );

      case 'NEG-ERR':
        if (data.length < 3) {
          throw FormatException('Invalid NEG-ERR message: insufficient fields');
        }
        return NegErrMessage(
          subscriptionId: data[1] as String,
          reason: data[2] as String,
        );

      default:
        return UnknownMessage(type: type, data: data);
    }
  }
}

/// EVENT message: relay sending a matching event (NIP-01).
class EventMessage extends RelayMessage {
  final String subscriptionId;
  final Event event;

  const EventMessage({required this.subscriptionId, required this.event});

  @override
  String toString() => 'EventMessage(sub: $subscriptionId, event: ${event.id})';
}

/// OK message: relay acknowledging an EVENT submission (NIP-01).
class OkMessage extends RelayMessage {
  final String eventId;
  final bool accepted;
  final String message;

  const OkMessage({
    required this.eventId,
    required this.accepted,
    required this.message,
  });

  /// Check if the rejection reason starts with a known machine-readable prefix.
  String? get reason {
    if (accepted || message.isEmpty) return null;
    final prefixes = [
      'duplicate',
      'pow',
      'blocked',
      'rate-limited',
      'invalid',
      'restricted',
      'mute',
      'error',
    ];
    for (final prefix in prefixes) {
      if (message.startsWith('$prefix:') || message == prefix) {
        return prefix;
      }
    }
    return null;
  }

  @override
  String toString() =>
      'OkMessage(event: $eventId, accepted: $accepted, message: $message)';
}

/// EOSE message: end of stored events for a subscription (NIP-01).
class EoseMessage extends RelayMessage {
  final String subscriptionId;

  const EoseMessage({required this.subscriptionId});

  @override
  String toString() => 'EoseMessage(sub: $subscriptionId)';
}

/// CLOSED message: relay closed a subscription (NIP-01).
class ClosedMessage extends RelayMessage {
  final String subscriptionId;
  final String message;

  const ClosedMessage({required this.subscriptionId, required this.message});

  @override
  String toString() => 'ClosedMessage(sub: $subscriptionId, message: $message)';
}

/// NOTICE message: human-readable relay notice (NIP-01).
class NoticeMessage extends RelayMessage {
  final String message;

  const NoticeMessage({required this.message});

  @override
  String toString() => 'NoticeMessage(message: $message)';
}

/// AUTH message: relay requesting authentication (NIP-42).
class AuthMessage extends RelayMessage {
  final String challenge;

  const AuthMessage({required this.challenge});

  @override
  String toString() => 'AuthMessage(challenge: $challenge)';
}

/// COUNT message: relay returning count results (NIP-45).
class CountMessage extends RelayMessage {
  final String subscriptionId;
  final int count;
  final bool? approximate;

  const CountMessage({
    required this.subscriptionId,
    required this.count,
    this.approximate,
  });

  @override
  String toString() =>
      'CountMessage(sub: $subscriptionId, count: $count, approximate: $approximate)';
}

/// NEG-MSG message: negentropy reconciliation response (NIP-77).
class NegMsgMessage extends RelayMessage {
  final String subscriptionId;
  final String message;

  const NegMsgMessage({required this.subscriptionId, required this.message});

  @override
  String toString() =>
      'NegMsgMessage(sub: $subscriptionId, message: ${message.length} chars)';
}

/// NEG-ERR message: negentropy error (NIP-77).
class NegErrMessage extends RelayMessage {
  final String subscriptionId;
  final String reason;

  const NegErrMessage({required this.subscriptionId, required this.reason});

  @override
  String toString() => 'NegErrMessage(sub: $subscriptionId, reason: $reason)';
}

/// Unknown/unrecognized relay message.
class UnknownMessage extends RelayMessage {
  final String type;
  final List<dynamic> data;

  const UnknownMessage({required this.type, required this.data});

  @override
  String toString() => 'UnknownMessage(type: $type)';
}
