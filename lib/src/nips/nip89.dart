import 'dart:convert';

import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-89: Recommended Application Handlers.
///
/// Kind 31989 for handler recommendations and kind 31990 for
/// handler information, enabling event kind-specific app discovery.
class Nip89 {
  const Nip89._();

  /// Create a handler information event.
  static Event createHandlerInfo({
    required String privateKey,
    required String identifier,
    required String name,
    required List<int> handledKinds,
    String? about,
    String? picture,
    String? website,
    List<List<String>> additionalTags = const [],
  }) {
    final content = jsonEncode({
      'name': name,
      if (about != null) 'about': about,
      if (picture != null) 'picture': picture,
      if (website != null) 'website': website,
    });

    final tags = <List<String>>[
      ['d', identifier],
      for (final kind in handledKinds) ['k', kind.toString()],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.handlerInformation,
      content: content,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a handler recommendation.
  static Event createHandlerRecommendation({
    required String privateKey,
    required String identifier,
    required String handlerEventCoordinate,
    List<List<String>> additionalTags = const [],
  }) {
    return Event.sign(
      kind: EventKind.handlerRecommendation,
      content: '',
      tags: [
        ['d', identifier],
        ['a', handlerEventCoordinate],
        ...additionalTags,
      ],
      privateKey: privateKey,
    );
  }
}
