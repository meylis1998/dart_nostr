import 'dart:typed_data';

/// Bech32 encoding/decoding for Nostr (NIP-19).
///
/// Implements bech32 as specified in BIP-173, used by NIP-19 for
/// human-readable encoding of keys and identifiers.
class Bech32 {
  static const String _charset = 'qpzry9x8gf2tvdw0s3jn54khce6mua7l';

  static const List<int> _generator = [
    0x3b6a57b2,
    0x26508e6d,
    0x1ea119fa,
    0x3d4233dd,
    0x2a1462b3,
  ];

  const Bech32._();

  /// Encode data with a human-readable part (HRP) to bech32 format.
  static String encode(String hrp, Uint8List data) {
    final converted = _convertBits(data, 8, 5, true);
    if (converted == null) {
      throw FormatException('Failed to convert bits for bech32 encoding');
    }
    return _bech32Encode(hrp, converted);
  }

  /// Decode a bech32 string to its HRP and data.
  static Bech32Data decode(String bech32String) {
    final result = _bech32Decode(bech32String);
    final converted = _convertBits(
      Uint8List.fromList(result.data),
      5,
      8,
      false,
    );
    if (converted == null) {
      throw FormatException('Failed to convert bits for bech32 decoding');
    }
    return Bech32Data(hrp: result.hrp, data: converted);
  }

  static int _polymod(List<int> values) {
    var chk = 1;
    for (final v in values) {
      final b = chk >> 25;
      chk = ((chk & 0x1ffffff) << 5) ^ v;
      for (var i = 0; i < 5; i++) {
        if (((b >> i) & 1) != 0) {
          chk ^= _generator[i];
        }
      }
    }
    return chk;
  }

  static List<int> _hrpExpand(String hrp) {
    final result = <int>[];
    for (var i = 0; i < hrp.length; i++) {
      result.add(hrp.codeUnitAt(i) >> 5);
    }
    result.add(0);
    for (var i = 0; i < hrp.length; i++) {
      result.add(hrp.codeUnitAt(i) & 31);
    }
    return result;
  }

  static bool _verifyChecksum(String hrp, List<int> data) {
    return _polymod([..._hrpExpand(hrp), ...data]) == 1;
  }

  static List<int> _createChecksum(String hrp, List<int> data) {
    final values = [..._hrpExpand(hrp), ...data, 0, 0, 0, 0, 0, 0];
    final polymod = _polymod(values) ^ 1;
    final result = <int>[];
    for (var i = 0; i < 6; i++) {
      result.add((polymod >> (5 * (5 - i))) & 31);
    }
    return result;
  }

  static String _bech32Encode(String hrp, List<int> data) {
    final combined = [...data, ..._createChecksum(hrp, data)];
    final buffer = StringBuffer('${hrp}1');
    for (final d in combined) {
      buffer.write(_charset[d]);
    }
    return buffer.toString();
  }

  static Bech32Data _bech32Decode(String bechString) {
    final lower = bechString.toLowerCase();
    final pos = lower.lastIndexOf('1');
    // NIP-19 TLV-encoded entities can exceed the standard 90-char bech32 limit
    if (pos < 1 || pos + 7 > lower.length) {
      throw FormatException('Invalid bech32 string: $bechString');
    }

    final hrp = lower.substring(0, pos);
    final data = <int>[];
    for (var i = pos + 1; i < lower.length; i++) {
      final d = _charset.indexOf(lower[i]);
      if (d == -1) {
        throw FormatException('Invalid bech32 character: ${lower[i]}');
      }
      data.add(d);
    }

    if (!_verifyChecksum(hrp, data)) {
      throw FormatException('Invalid bech32 checksum');
    }

    return Bech32Data(
      hrp: hrp,
      data: Uint8List.fromList(data.sublist(0, data.length - 6)),
    );
  }

  static Uint8List? _convertBits(
    Uint8List data,
    int fromBits,
    int toBits,
    bool pad,
  ) {
    var acc = 0;
    var bits = 0;
    final result = <int>[];
    final maxv = (1 << toBits) - 1;

    for (final value in data) {
      if (value < 0 || (value >> fromBits) != 0) return null;
      acc = (acc << fromBits) | value;
      bits += fromBits;
      while (bits >= toBits) {
        bits -= toBits;
        result.add((acc >> bits) & maxv);
      }
    }

    if (pad) {
      if (bits > 0) {
        result.add((acc << (toBits - bits)) & maxv);
      }
    } else if (bits >= fromBits || ((acc << (toBits - bits)) & maxv) != 0) {
      return null;
    }

    return Uint8List.fromList(result);
  }
}

/// Decoded bech32 data.
class Bech32Data {
  final String hrp;
  final Uint8List data;

  const Bech32Data({required this.hrp, required this.data});
}
