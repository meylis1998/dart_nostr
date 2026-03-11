import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-90: Data Vending Machines (DVM).
///
/// Defines job requests (kinds 5000-5999), job results (kinds 6000-6999),
/// and job feedback (kind 7000) for decentralized computation services.
class Nip90 {
  const Nip90._();

  // Common DVM job kinds
  static const int textExtraction = 5000;
  static const int summarization = 5001;
  static const int translation = 5002;
  static const int textGeneration = 5050;
  static const int imageGeneration = 5100;
  static const int textToSpeech = 5250;
  static const int discovery = 5300;

  /// Create a job request.
  static Event createJobRequest({
    required String privateKey,
    required int jobKind,
    required List<JobInput> inputs,
    Map<String, String> params = const {},
    int? bid,
    List<String> serviceProviders = const [],
    List<List<String>> additionalTags = const [],
  }) {
    assert(jobKind >= 5000 && jobKind <= 5999, 'Job request kinds: 5000-5999');

    final tags = <List<String>>[
      for (final input in inputs) input.toTag(),
      for (final entry in params.entries) ['param', entry.key, entry.value],
      if (bid != null) ['bid', bid.toString()],
      for (final pk in serviceProviders) ['p', pk],
      ...additionalTags,
    ];

    return Event.sign(
      kind: jobKind,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a job result.
  static Event createJobResult({
    required String privateKey,
    required String jobRequestEventId,
    required String requesterPubkey,
    required int resultKind,
    required String content,
    int? amount,
    String? bolt11,
    List<List<String>> additionalTags = const [],
  }) {
    assert(
      resultKind >= 6000 && resultKind <= 6999,
      'Job result kinds: 6000-6999',
    );

    final tags = <List<String>>[
      ['e', jobRequestEventId],
      ['p', requesterPubkey],
      if (amount != null)
        ['amount', amount.toString(), if (bolt11 != null) bolt11],
      ...additionalTags,
    ];

    return Event.sign(
      kind: resultKind,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create job feedback.
  static Event createJobFeedback({
    required String privateKey,
    required String jobRequestEventId,
    required DvmFeedbackStatus status,
    String? extraInfo,
    int? amount,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['e', jobRequestEventId],
      ['status', status.value, if (extraInfo != null) extraInfo],
      if (amount != null) ['amount', amount.toString()],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.jobFeedback,
      content: extraInfo ?? '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Get the result kind for a given request kind.
  static int resultKindFor(int requestKind) => requestKind + 1000;
}

/// DVM job input.
class JobInput {
  final String type;
  final String value;
  final String? relayUrl;
  final String? marker;

  const JobInput({
    required this.type,
    required this.value,
    this.relayUrl,
    this.marker,
  });

  /// Create a text input.
  factory JobInput.text(String text) => JobInput(type: 'text', value: text);

  /// Create an event input.
  factory JobInput.event(String eventId, {String? relayUrl}) =>
      JobInput(type: 'event', value: eventId, relayUrl: relayUrl);

  /// Create a URL input.
  factory JobInput.url(String url) => JobInput(type: 'url', value: url);

  /// Create a job input (chain from previous DVM result).
  factory JobInput.job(String eventId) => JobInput(type: 'job', value: eventId);

  List<String> toTag() {
    final tag = ['i', value, type];
    if (relayUrl != null) tag.add(relayUrl!);
    if (marker != null) tag.add(marker!);
    return tag;
  }
}

/// DVM feedback status.
enum DvmFeedbackStatus {
  paymentRequired('payment-required'),
  processing('processing'),
  error('error'),
  success('success'),
  partial('partial');

  final String value;
  const DvmFeedbackStatus(this.value);
}
