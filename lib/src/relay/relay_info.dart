import 'dart:convert';

import 'package:http/http.dart' as http;

/// Relay information document as defined by NIP-11.
///
/// Contains metadata about a relay's capabilities and policies.
class RelayInformation {
  final String? name;
  final String? description;
  final String? pubkey;
  final String? contact;
  final List<int>? supportedNips;
  final String? software;
  final String? version;
  final String? icon;
  final RelayLimitation? limitation;
  final List<RelayRetention>? retention;
  final List<String>? relayCountries;
  final List<String>? languageTags;
  final List<String>? tags;
  final String? postingPolicy;
  final RelayFees? fees;

  /// The relay's own pubkey (used for NIP-43 relay access metadata).
  final String? self;

  /// URL for relay payment information.
  final String? paymentsUrl;

  /// The raw JSON data (preserves unknown fields).
  final Map<String, dynamic> rawData;

  const RelayInformation({
    this.name,
    this.description,
    this.pubkey,
    this.contact,
    this.supportedNips,
    this.software,
    this.version,
    this.icon,
    this.limitation,
    this.retention,
    this.relayCountries,
    this.languageTags,
    this.tags,
    this.postingPolicy,
    this.fees,
    this.self,
    this.paymentsUrl,
    this.rawData = const {},
  });

  /// Fetch the relay information document from a relay URL.
  ///
  /// Converts wss:// to https:// and ws:// to http:// for the HTTP request,
  /// then sets the Accept header to `application/nostr+json`.
  static Future<RelayInformation> fetch(
    String relayUrl, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    var httpUrl = relayUrl
        .replaceFirst('wss://', 'https://')
        .replaceFirst('ws://', 'http://');

    // Remove trailing slash
    if (httpUrl.endsWith('/')) {
      httpUrl = httpUrl.substring(0, httpUrl.length - 1);
    }

    final response = await http
        .get(Uri.parse(httpUrl), headers: {'Accept': 'application/nostr+json'})
        .timeout(timeout);

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to fetch relay info from $relayUrl: ${response.statusCode}',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return RelayInformation.fromJson(json);
  }

  factory RelayInformation.fromJson(Map<String, dynamic> json) {
    return RelayInformation(
      name: json['name'] as String?,
      description: json['description'] as String?,
      pubkey: json['pubkey'] as String?,
      contact: json['contact'] as String?,
      supportedNips: (json['supported_nips'] as List?)
          ?.map((e) => e as int)
          .toList(),
      software: json['software'] as String?,
      version: json['version'] as String?,
      icon: json['icon'] as String?,
      limitation: json['limitation'] != null
          ? RelayLimitation.fromJson(json['limitation'] as Map<String, dynamic>)
          : null,
      retention: (json['retention'] as List?)
          ?.map((e) => RelayRetention.fromJson(e as Map<String, dynamic>))
          .toList(),
      relayCountries: (json['relay_countries'] as List?)
          ?.map((e) => e as String)
          .toList(),
      languageTags: (json['language_tags'] as List?)
          ?.map((e) => e as String)
          .toList(),
      tags: (json['tags'] as List?)?.map((e) => e as String).toList(),
      postingPolicy: json['posting_policy'] as String?,
      fees: json['fees'] != null
          ? RelayFees.fromJson(json['fees'] as Map<String, dynamic>)
          : null,
      self: json['self'] as String?,
      paymentsUrl: json['payments_url'] as String?,
      rawData: json,
    );
  }

  Map<String, dynamic> toJson() => Map.from(rawData);

  @override
  String toString() => 'RelayInformation(name: $name, nips: $supportedNips)';
}

/// Relay limitations as part of NIP-11.
class RelayLimitation {
  final int? maxMessageLength;
  final int? maxSubscriptions;
  final int? maxFilters;
  final int? maxLimit;
  final int? maxSubidLength;
  final int? maxEventTags;
  final int? maxContentLength;
  final int? minPowDifficulty;
  final bool? authRequired;
  final bool? paymentRequired;
  final bool? restrictedWrites;
  final int? createdAtLowerLimit;
  final int? createdAtUpperLimit;

  const RelayLimitation({
    this.maxMessageLength,
    this.maxSubscriptions,
    this.maxFilters,
    this.maxLimit,
    this.maxSubidLength,
    this.maxEventTags,
    this.maxContentLength,
    this.minPowDifficulty,
    this.authRequired,
    this.paymentRequired,
    this.restrictedWrites,
    this.createdAtLowerLimit,
    this.createdAtUpperLimit,
  });

  factory RelayLimitation.fromJson(Map<String, dynamic> json) {
    return RelayLimitation(
      maxMessageLength: json['max_message_length'] as int?,
      maxSubscriptions: json['max_subscriptions'] as int?,
      maxFilters: json['max_filters'] as int?,
      maxLimit: json['max_limit'] as int?,
      maxSubidLength: json['max_subid_length'] as int?,
      maxEventTags: json['max_event_tags'] as int?,
      maxContentLength: json['max_content_length'] as int?,
      minPowDifficulty: json['min_pow_difficulty'] as int?,
      authRequired: json['auth_required'] as bool?,
      paymentRequired: json['payment_required'] as bool?,
      restrictedWrites: json['restricted_writes'] as bool?,
      createdAtLowerLimit: json['created_at_lower_limit'] as int?,
      createdAtUpperLimit: json['created_at_upper_limit'] as int?,
    );
  }
}

/// Relay retention policies as part of NIP-11.
class RelayRetention {
  final Map<String, dynamic> rawData;

  const RelayRetention({this.rawData = const {}});

  factory RelayRetention.fromJson(Map<String, dynamic> json) {
    return RelayRetention(rawData: json);
  }
}

/// Relay fee schedule as part of NIP-11.
class RelayFees {
  final List<RelayFeeEntry>? admission;
  final List<RelayFeeEntry>? subscription;
  final List<RelayFeeEntry>? publication;

  const RelayFees({this.admission, this.subscription, this.publication});

  factory RelayFees.fromJson(Map<String, dynamic> json) {
    return RelayFees(
      admission: (json['admission'] as List?)
          ?.map((e) => RelayFeeEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      subscription: (json['subscription'] as List?)
          ?.map((e) => RelayFeeEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      publication: (json['publication'] as List?)
          ?.map((e) => RelayFeeEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// A fee entry in relay fee schedules.
class RelayFeeEntry {
  final int? amount;
  final String? unit;
  final String? period;
  final List<int>? kinds;

  const RelayFeeEntry({this.amount, this.unit, this.period, this.kinds});

  factory RelayFeeEntry.fromJson(Map<String, dynamic> json) {
    return RelayFeeEntry(
      amount: json['amount'] as int?,
      unit: json['unit'] as String?,
      period: json['period'] as String?,
      kinds: (json['kinds'] as List?)?.map((e) => e as int).toList(),
    );
  }
}
