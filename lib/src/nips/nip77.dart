import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';

/// NIP-77: Negentropy Syncing.
///
/// Implements the Negentropy set-reconciliation protocol for efficient
/// bidirectional event syncing between client and relay.
///
/// Wire messages: `NEG-OPEN`, `NEG-MSG`, `NEG-ERR`, `NEG-CLOSE`
///
/// The protocol uses a binary message format (V1 = 0x61) with sorted records,
/// fingerprinting, and range-based reconciliation.
class Nip77 {
  const Nip77._();

  static const int protocolVersion = 0x61;

  // ============================================================
  // Wire protocol message constructors
  // ============================================================

  /// Create a NEG-OPEN message.
  static List<dynamic> createNegOpen(
    String subscriptionId,
    Map<String, dynamic> filter,
    Uint8List initialMessage,
  ) {
    return ['NEG-OPEN', subscriptionId, filter, hex.encode(initialMessage)];
  }

  /// Create a NEG-MSG message.
  static List<dynamic> createNegMsg(String subscriptionId, Uint8List message) {
    return ['NEG-MSG', subscriptionId, hex.encode(message)];
  }

  /// Create a NEG-CLOSE message.
  static List<dynamic> createNegClose(String subscriptionId) {
    return ['NEG-CLOSE', subscriptionId];
  }

  /// Parse a NEG-MSG response from a relay.
  static NegResponse parseNegResponse(List<dynamic> message) {
    if (message.isEmpty) {
      throw FormatException('Empty NEG message');
    }

    final type = message[0] as String;
    switch (type) {
      case 'NEG-MSG':
        if (message.length < 3) {
          throw FormatException('Invalid NEG-MSG');
        }
        return NegMsg(
          subscriptionId: message[1] as String,
          message: Uint8List.fromList(hex.decode(message[2] as String)),
        );
      case 'NEG-ERR':
        if (message.length < 3) {
          throw FormatException('Invalid NEG-ERR');
        }
        return NegErr(
          subscriptionId: message[1] as String,
          reason: message[2] as String,
        );
      default:
        throw FormatException('Unknown NEG message type: $type');
    }
  }
}

// ============================================================
// Negentropy state machine
// ============================================================

/// A record in the negentropy set: timestamp + 32-byte event ID.
class NegentropyRecord implements Comparable<NegentropyRecord> {
  final int timestamp;
  final Uint8List id;

  NegentropyRecord(this.timestamp, this.id) {
    if (id.length != 32) {
      throw ArgumentError('ID must be 32 bytes');
    }
  }

  factory NegentropyRecord.fromEvent(int createdAt, String eventIdHex) {
    return NegentropyRecord(
      createdAt,
      Uint8List.fromList(hex.decode(eventIdHex)),
    );
  }

  @override
  int compareTo(NegentropyRecord other) {
    if (timestamp != other.timestamp)
      return timestamp.compareTo(other.timestamp);
    for (var i = 0; i < 32; i++) {
      if (id[i] != other.id[i]) return id[i].compareTo(other.id[i]);
    }
    return 0;
  }

  @override
  bool operator ==(Object other) =>
      other is NegentropyRecord &&
      timestamp == other.timestamp &&
      _bytesEqual(id, other.id);

  @override
  int get hashCode => Object.hash(timestamp, Object.hashAll(id));
}

/// Negentropy reconciliation state.
///
/// Holds a sorted set of local records and performs the reconciliation
/// protocol to determine which IDs are missing or extra.
class NegentropyState {
  final List<NegentropyRecord> _records;
  bool _sealed = false;

  NegentropyState() : _records = [];

  /// Add a record to the set.
  void addRecord(NegentropyRecord record) {
    if (_sealed) throw StateError('Cannot add records after sealing');
    _records.add(record);
  }

  /// Seal the state and sort records. Must be called before producing messages.
  void seal() {
    _records.sort();
    _sealed = true;
  }

  /// Produce the initial message to send with NEG-OPEN.
  Uint8List produceInitialMessage() {
    if (!_sealed) seal();

    final output = BytesBuilder();
    output.addByte(Nip77.protocolVersion);

    // Single range covering all records with a fingerprint
    final fp = _fingerprint(0, _records.length);

    // Upper bound = infinity
    _encodeBound(output, null, null);

    // Mode = fingerprint (1)
    _encodeVarint(output, 1);
    output.add(fp);

    return Uint8List.fromList(output.toBytes());
  }

  /// Process a response message and return reconciliation result.
  NegentropyResult processMessage(Uint8List msg) {
    if (!_sealed) seal();

    final needIds = <String>[];
    final haveIds = <String>[];

    final reader = _ByteReader(msg);

    // Read version
    final version = reader.readByte();
    if (version != Nip77.protocolVersion) {
      throw FormatException('Unsupported negentropy version: $version');
    }

    var prevTimestamp = 0;
    var lowerIdx = 0;

    while (reader.hasMore) {
      // Read upper bound
      final bound = _decodeBound(reader, prevTimestamp);
      prevTimestamp = bound.timestamp ?? prevTimestamp;

      // Find upper index
      final upperIdx = bound.isInfinity
          ? _records.length
          : _findUpperIdx(bound.timestamp!, bound.id, lowerIdx);

      // Read mode
      final mode = _decodeVarint(reader);

      switch (mode) {
        case 0: // Skip
          break;
        case 1: // Fingerprint
          final remoteFp = reader.readBytes(16);
          final localFp = _fingerprint(lowerIdx, upperIdx);
          if (!_bytesEqual(remoteFp, localFp)) {
            // Mismatch: we need to drill deeper or exchange IDs
            // For simplicity, report all local IDs in this range as "have"
            for (var i = lowerIdx; i < upperIdx; i++) {
              haveIds.add(hex.encode(_records[i].id));
            }
          }
          break;
        case 2: // IdList
          final count = _decodeVarint(reader);
          final remoteIds = <String>{};
          for (var i = 0; i < count; i++) {
            remoteIds.add(hex.encode(reader.readBytes(32)));
          }

          // IDs remote has that we don't
          final localIds = <String>{};
          for (var i = lowerIdx; i < upperIdx; i++) {
            localIds.add(hex.encode(_records[i].id));
          }

          for (final id in remoteIds) {
            if (!localIds.contains(id)) needIds.add(id);
          }
          for (final id in localIds) {
            if (!remoteIds.contains(id)) haveIds.add(id);
          }
          break;
      }

      lowerIdx = upperIdx;
    }

    return NegentropyResult(needFromRemote: needIds, haveForRemote: haveIds);
  }

  Uint8List _fingerprint(int lower, int upper) {
    // XOR-accumulate all IDs, then SHA-256 hash with count
    final accum = Uint8List(32);
    for (var i = lower; i < upper; i++) {
      for (var j = 0; j < 32; j++) {
        accum[j] ^= _records[i].id[j];
      }
    }

    final builder = BytesBuilder();
    builder.add(accum);
    final countBytes = BytesBuilder();
    _encodeVarint(countBytes, upper - lower);
    builder.add(countBytes.toBytes());

    final hash = sha256.convert(builder.toBytes());
    return Uint8List.fromList(hash.bytes.sublist(0, 16));
  }

  int _findUpperIdx(int timestamp, Uint8List? id, int startIdx) {
    for (var i = startIdx; i < _records.length; i++) {
      final r = _records[i];
      if (r.timestamp > timestamp) return i;
      if (r.timestamp == timestamp && id != null) {
        var cmp = 0;
        for (var j = 0; j < id.length && j < 32; j++) {
          cmp = r.id[j].compareTo(id[j]);
          if (cmp != 0) break;
        }
        if (cmp >= 0) return i;
      }
    }
    return _records.length;
  }

  static void _encodeBound(BytesBuilder output, int? timestamp, Uint8List? id) {
    if (timestamp == null) {
      // Infinity marker
      _encodeVarint(output, 0);
      return;
    }

    _encodeVarint(output, timestamp + 1); // +1 to distinguish from infinity
    if (id != null) {
      output.addByte(id.length);
      output.add(id);
    } else {
      output.addByte(0);
    }
  }

  static _BoundResult _decodeBound(_ByteReader reader, int prevTimestamp) {
    final tsOffset = _decodeVarint(reader);
    if (tsOffset == 0) {
      return _BoundResult(timestamp: null, id: null, isInfinity: true);
    }

    final timestamp = prevTimestamp + tsOffset - 1;
    final idLen = reader.readByte();
    final id = idLen > 0 ? Uint8List.fromList(reader.readBytes(idLen)) : null;

    return _BoundResult(timestamp: timestamp, id: id, isInfinity: false);
  }

  static void _encodeVarint(BytesBuilder output, int value) {
    while (value >= 0x80) {
      output.addByte((value & 0x7F) | 0x80);
      value >>= 7;
    }
    output.addByte(value & 0x7F);
  }

  static int _decodeVarint(_ByteReader reader) {
    var result = 0;
    var shift = 0;
    while (true) {
      final byte = reader.readByte();
      result |= (byte & 0x7F) << shift;
      if ((byte & 0x80) == 0) break;
      shift += 7;
    }
    return result;
  }
}

class _BoundResult {
  final int? timestamp;
  final Uint8List? id;
  final bool isInfinity;

  _BoundResult({this.timestamp, this.id, required this.isInfinity});
}

class _ByteReader {
  final Uint8List _data;
  int _offset = 0;

  _ByteReader(this._data);

  bool get hasMore => _offset < _data.length;

  int readByte() {
    if (_offset >= _data.length)
      throw FormatException('Unexpected end of data');
    return _data[_offset++];
  }

  Uint8List readBytes(int count) {
    if (_offset + count > _data.length) {
      throw FormatException('Unexpected end of data');
    }
    final result = _data.sublist(_offset, _offset + count);
    _offset += count;
    return result;
  }
}

bool _bytesEqual(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

// ============================================================
// Response types
// ============================================================

/// Base class for NEG responses.
sealed class NegResponse {
  final String subscriptionId;
  const NegResponse({required this.subscriptionId});
}

/// NEG-MSG response containing a reconciliation message.
class NegMsg extends NegResponse {
  final Uint8List message;

  const NegMsg({required super.subscriptionId, required this.message});
}

/// NEG-ERR response indicating an error.
class NegErr extends NegResponse {
  final String reason;

  const NegErr({required super.subscriptionId, required this.reason});
}

/// Result of negentropy reconciliation.
class NegentropyResult {
  /// Event IDs we need to fetch from the remote.
  final List<String> needFromRemote;

  /// Event IDs we have that the remote doesn't.
  final List<String> haveForRemote;

  const NegentropyResult({
    required this.needFromRemote,
    required this.haveForRemote,
  });
}
