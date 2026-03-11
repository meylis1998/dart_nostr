import '../core/event.dart';

/// NIP-C0: Code Snippets.
///
/// Kind 1337 for sharing code snippets. Content is the raw code,
/// with metadata in tags (language, filename, license, etc.).
class NipC0 {
  const NipC0._();

  /// Code snippet event kind.
  static const int codeSnippetKind = 1337;

  /// Create a code snippet event (kind 1337).
  static Event createCodeSnippet({
    required String privateKey,
    required String code,
    String? language,
    String? filename,
    String? extension,
    String? description,
    String? runtime,
    String? license,
    List<String> dependencies = const [],
    String? repoUrl,
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      if (language != null) ['l', language],
      if (filename != null) ['name', filename],
      if (extension != null) ['extension', extension],
      if (description != null) ['description', description],
      if (runtime != null) ['runtime', runtime],
      if (license != null) ['license', license],
      for (final dep in dependencies) ['dep', dep],
      if (repoUrl != null) ['repo', repoUrl],
      ['alt', 'Code snippet${language != null ? ' ($language)' : ''}'],
      ...additionalTags,
    ];

    return Event.sign(
      kind: codeSnippetKind,
      content: code,
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse code snippet data from an event.
  static CodeSnippetData parseCodeSnippet(Event event) {
    return CodeSnippetData(
      code: event.content,
      language: event.getFirstTagValue('l'),
      filename: event.getFirstTagValue('name'),
      extension: event.getFirstTagValue('extension'),
      description: event.getFirstTagValue('description'),
      runtime: event.getFirstTagValue('runtime'),
      license: event.getFirstTagValue('license'),
      dependencies: event
          .getTagsByName('dep')
          .map((t) => t.length > 1 ? t[1] : '')
          .where((s) => s.isNotEmpty)
          .toList(),
      repoUrl: event.getFirstTagValue('repo'),
    );
  }

  /// Check if an event is a code snippet.
  static bool isCodeSnippet(Event event) => event.kind == codeSnippetKind;
}

/// Parsed code snippet data.
class CodeSnippetData {
  final String code;
  final String? language;
  final String? filename;
  final String? extension;
  final String? description;
  final String? runtime;
  final String? license;
  final List<String> dependencies;
  final String? repoUrl;

  const CodeSnippetData({
    required this.code,
    this.language,
    this.filename,
    this.extension,
    this.description,
    this.runtime,
    this.license,
    this.dependencies = const [],
    this.repoUrl,
  });
}
