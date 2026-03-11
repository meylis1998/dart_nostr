import 'dart:convert';
import 'dart:typed_data';

/// TLV (Type-Length-Value) encoding/decoding for NIP-19 shareable identifiers.
///
/// TLV format: each entry is [type: 1 byte] [length: 1 byte] [value: N bytes].
class TLV {
  const TLV._();

  /// Standard TLV type identifiers for NIP-19.
  static const int typeSpecial = 0;
  static const int typeRelay = 1;
  static const int typeAuthor = 2;
  static const int typeKind = 3;

  /// Encode a list of TLV entries to bytes.
  static Uint8List encode(List<TLVEntry> entries) {
    final buffer = BytesBuilder();
    for (final entry in entries) {
      if (entry.value.length > 255) {
        throw ArgumentError(
          'TLV value too long (${entry.value.length} bytes, max 255)',
        );
      }
      buffer.addByte(entry.type);
      buffer.addByte(entry.value.length);
      buffer.add(entry.value);
    }
    return buffer.toBytes();
  }

  /// Decode bytes into a list of TLV entries.
  static List<TLVEntry> decode(Uint8List data) {
    final entries = <TLVEntry>[];
    var offset = 0;

    while (offset < data.length) {
      if (offset + 2 > data.length) {
        throw FormatException('Incomplete TLV entry at offset $offset');
      }

      final type = data[offset];
      final length = data[offset + 1];
      offset += 2;

      if (offset + length > data.length) {
        throw FormatException(
          'TLV entry at offset ${offset - 2} claims $length bytes, '
          'but only ${data.length - offset} remaining',
        );
      }

      final value = data.sublist(offset, offset + length);
      entries.add(TLVEntry(type: type, value: value));
      offset += length;
    }

    return entries;
  }

  /// Get all entries of a given type.
  static List<TLVEntry> getEntriesByType(List<TLVEntry> entries, int type) {
    return entries.where((e) => e.type == type).toList();
  }

  /// Get the first entry of a given type, or null.
  static TLVEntry? getFirstEntry(List<TLVEntry> entries, int type) {
    for (final entry in entries) {
      if (entry.type == type) return entry;
    }
    return null;
  }
}

/// A single TLV entry.
class TLVEntry {
  final int type;
  final Uint8List value;

  const TLVEntry({required this.type, required this.value});

  /// Get the value as a UTF-8 string.
  String get stringValue => utf8.decode(value);

  /// Get the value as a 32-bit big-endian integer.
  int get intValue {
    if (value.length != 4) {
      throw FormatException('Expected 4 bytes for int, got ${value.length}');
    }
    return (value[0] << 24) | (value[1] << 16) | (value[2] << 8) | value[3];
  }

  @override
  String toString() => 'TLVEntry(type: $type, length: ${value.length})';
}
