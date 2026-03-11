import '../core/event.dart';

/// NIP-A0: Voice Messages.
///
/// Kind 1222 for root voice messages, kind 1244 for voice replies (NIP-22).
/// Content is the audio URL, with optional `imeta` tag for waveform and duration.
class NipA0 {
  const NipA0._();

  /// Root voice message kind.
  static const int voiceMessageKind = 1222;

  /// Voice reply kind (NIP-22).
  static const int voiceReplyKind = 1244;

  /// Create a voice message event (kind 1222).
  static Event createVoiceMessage({
    required String privateKey,
    required String audioUrl,
    List<int>? waveform,
    int? duration,
    List<String> hashtags = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      _buildImetaTag(audioUrl, waveform: waveform, duration: duration),
      for (final tag in hashtags) ['t', tag],
      ['alt', 'Voice message'],
      ...additionalTags,
    ];

    return Event.sign(
      kind: voiceMessageKind,
      content: audioUrl,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a voice reply (kind 1244) using NIP-22.
  static Event createVoiceReply({
    required String privateKey,
    required String audioUrl,
    required String rootEventId,
    required String rootPubkey,
    String? relayUrl,
    List<int>? waveform,
    int? duration,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      _buildImetaTag(audioUrl, waveform: waveform, duration: duration),
      ['E', rootEventId, relayUrl ?? '', rootPubkey],
      ['K', voiceMessageKind.toString()],
      ['p', rootPubkey],
      ['alt', 'Voice reply'],
      ...additionalTags,
    ];

    return Event.sign(
      kind: voiceReplyKind,
      content: audioUrl,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse voice message data from an event.
  static VoiceMessageData parseVoiceMessage(Event event) {
    final imetaTags = event.getTagsByName('imeta');
    List<int>? waveform;
    int? duration;

    for (final tag in imetaTags) {
      for (var i = 1; i < tag.length; i++) {
        final entry = tag[i];
        if (entry.startsWith('waveform ')) {
          waveform = entry
              .substring(9)
              .split(' ')
              .map((s) => int.tryParse(s) ?? 0)
              .toList();
        } else if (entry.startsWith('duration ')) {
          duration = int.tryParse(entry.substring(9));
        }
      }
    }

    return VoiceMessageData(
      url: event.content,
      waveform: waveform,
      duration: duration,
    );
  }

  /// Check if an event is a voice message.
  static bool isVoiceMessage(Event event) =>
      event.kind == voiceMessageKind || event.kind == voiceReplyKind;

  static List<String> _buildImetaTag(
    String url, {
    List<int>? waveform,
    int? duration,
  }) {
    return [
      'imeta',
      'url $url',
      if (waveform != null) 'waveform ${waveform.join(' ')}',
      if (duration != null) 'duration $duration',
    ];
  }
}

/// Parsed voice message data.
class VoiceMessageData {
  final String url;
  final List<int>? waveform;
  final int? duration;

  const VoiceMessageData({required this.url, this.waveform, this.duration});
}
