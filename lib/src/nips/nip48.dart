import '../core/event.dart';

/// NIP-48: Proxy Tags.
///
/// Adds proxy tags to events that originate from or bridge to
/// other protocols (e.g., ActivityPub, RSS, ATProto).
class Nip48 {
  const Nip48._();

  /// Known proxy protocols.
  static const String protocolActivityPub = 'activitypub';
  static const String protocolAtproto = 'atproto';
  static const String protocolRss = 'rss';
  static const String protocolWeb = 'web';

  /// Create a proxy tag.
  static List<String> createTag(String uri, String protocol) {
    return ['proxy', uri, protocol];
  }

  /// Get the proxy information from an event.
  static ProxyInfo? getProxyInfo(Event event) {
    final tags = event.getTagsByName('proxy');
    if (tags.isEmpty) return null;

    final tag = tags.first;
    if (tag.length < 3) return null;

    return ProxyInfo(uri: tag[1], protocol: tag[2]);
  }

  /// Check if an event is proxied from another protocol.
  static bool isProxied(Event event) =>
      event.tags.any((t) => t.isNotEmpty && t[0] == 'proxy');
}

/// Proxy information for a bridged event.
class ProxyInfo {
  final String uri;
  final String protocol;

  const ProxyInfo({required this.uri, required this.protocol});
}
