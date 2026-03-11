import 'dart:convert';

import 'package:http/http.dart' as http;

import 'nip98.dart';

/// NIP-96: HTTP File Storage Integration.
///
/// Defines a protocol for uploading, downloading, and deleting files
/// on NIP-96 compatible servers with NIP-98 auth.
///
/// Note: This NIP is unrecommended — prefer Blossom (NIP-B7).
@Deprecated('NIP-96 is unrecommended. Prefer NIP-B7 (Blossom)')
class Nip96 {
  const Nip96._();

  /// Create a file storage client.
  static Nip96Client createClient({
    required String serverUrl,
    required String privateKey,
  }) {
    return Nip96Client(serverUrl: serverUrl, privateKey: privateKey);
  }
}

/// NIP-96 file storage client.
class Nip96Client {
  final String serverUrl;
  final String privateKey;
  final http.Client _httpClient;
  final Duration timeout;

  Nip96Client({
    required this.serverUrl,
    required this.privateKey,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 30),
  }) : _httpClient = httpClient ?? http.Client();

  /// Fetch the server's NIP-96 configuration.
  Future<Nip96ServerConfig> fetchServerConfig() async {
    final configUrl = '$serverUrl/.well-known/nostr/nip96.json';
    final response = await _httpClient
        .get(Uri.parse(configUrl))
        .timeout(timeout);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch NIP-96 config: ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return Nip96ServerConfig.fromJson(json);
  }

  /// Upload a file to the server.
  Future<Nip96UploadResponse> upload({
    required List<int> fileBytes,
    required String filename,
    String? caption,
    int? expiration,
    String? alt,
    String? mediaType,
  }) async {
    final config = await fetchServerConfig();
    final uploadUrl = config.apiUrl;

    final authEvent = Nip98.createAuthEvent(
      privateKey: privateKey,
      url: uploadUrl,
      method: 'POST',
    );
    final authHeader = Nip98.createAuthHeader(authEvent);

    final request = http.MultipartRequest('POST', Uri.parse(uploadUrl));
    request.headers['Authorization'] = authHeader;
    request.files.add(
      http.MultipartFile.fromBytes('file', fileBytes, filename: filename),
    );

    if (caption != null) request.fields['caption'] = caption;
    if (expiration != null) {
      request.fields['expiration'] = expiration.toString();
    }
    if (alt != null) request.fields['alt'] = alt;
    if (mediaType != null) request.fields['media_type'] = mediaType;

    final streamedResponse = await _httpClient.send(request).timeout(timeout);
    final responseBody = await streamedResponse.stream.bytesToString();

    if (streamedResponse.statusCode != 200 &&
        streamedResponse.statusCode != 201) {
      throw Exception('Upload failed: ${streamedResponse.statusCode}');
    }

    final json = jsonDecode(responseBody) as Map<String, dynamic>;
    return Nip96UploadResponse.fromJson(json);
  }

  /// Construct a download URL for a file.
  String downloadUrl(String sha256Hash, {String? extension}) {
    final ext = extension != null ? '.$extension' : '';
    return '$serverUrl/$sha256Hash$ext';
  }

  /// Delete a file from the server.
  Future<void> delete(String sha256Hash) async {
    final deleteUrl = '$serverUrl/$sha256Hash';
    final authEvent = Nip98.createAuthEvent(
      privateKey: privateKey,
      url: deleteUrl,
      method: 'DELETE',
    );
    final authHeader = Nip98.createAuthHeader(authEvent);

    final response = await _httpClient
        .delete(Uri.parse(deleteUrl), headers: {'Authorization': authHeader})
        .timeout(timeout);

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Delete failed: ${response.statusCode}');
    }
  }

  void dispose() => _httpClient.close();
}

/// NIP-96 server configuration.
class Nip96ServerConfig {
  final String apiUrl;
  final String? downloadUrl;
  final List<String> supportedMimeTypes;
  final int? maxUploadSize;

  const Nip96ServerConfig({
    required this.apiUrl,
    this.downloadUrl,
    this.supportedMimeTypes = const [],
    this.maxUploadSize,
  });

  factory Nip96ServerConfig.fromJson(Map<String, dynamic> json) {
    return Nip96ServerConfig(
      apiUrl: json['api_url'] as String? ?? '',
      downloadUrl: json['download_url'] as String?,
      supportedMimeTypes: json['supported_mime_types'] != null
          ? (json['supported_mime_types'] as List).cast<String>()
          : [],
      maxUploadSize: json['max_upload_size'] as int?,
    );
  }
}

/// NIP-96 upload response.
class Nip96UploadResponse {
  final String status;
  final String? message;
  final String? url;
  final String? sha256;
  final List<List<String>> nip94Tags;

  const Nip96UploadResponse({
    required this.status,
    this.message,
    this.url,
    this.sha256,
    this.nip94Tags = const [],
  });

  factory Nip96UploadResponse.fromJson(Map<String, dynamic> json) {
    final nip94Event = json['nip94_event'] as Map<String, dynamic>?;
    final tags = nip94Event?['tags'] as List?;

    return Nip96UploadResponse(
      status: json['status'] as String? ?? '',
      message: json['message'] as String?,
      url: _extractUrl(tags),
      sha256: _extractSha256(tags),
      nip94Tags:
          tags
              ?.map((t) => (t as List).map((e) => e.toString()).toList())
              .toList() ??
          [],
    );
  }

  static String? _extractUrl(List? tags) {
    if (tags == null) return null;
    for (final tag in tags) {
      if (tag is List && tag.isNotEmpty && tag[0] == 'url' && tag.length > 1) {
        return tag[1].toString();
      }
    }
    return null;
  }

  static String? _extractSha256(List? tags) {
    if (tags == null) return null;
    for (final tag in tags) {
      if (tag is List && tag.isNotEmpty && tag[0] == 'x' && tag.length > 1) {
        return tag[1].toString();
      }
    }
    return null;
  }
}
