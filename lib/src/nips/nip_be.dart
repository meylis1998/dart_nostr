import 'dart:typed_data';
import 'dart:io';

/// NIP-BE: Nostr BLE Communications Protocol.
///
/// Protocol definitions for Bluetooth Low Energy (BLE) communication
/// between Nostr clients. Actual BLE GATT server/client implementation
/// requires platform-specific Flutter plugins (e.g., `flutter_blue_plus`).
///
/// This file defines the protocol layer: UUIDs, chunking, and message format.
class NipBE {
  const NipBE._();

  /// BLE Service UUID for Nostr.
  static const String serviceUuid = 'c3e89c47-0c5e-4a20-84cd-2368e1ab452f';

  /// BLE Characteristic UUID for reading.
  static const String readCharacteristicUuid =
      '412f2141-6265-4a01-b7b6-5c01b1f0eb7a';

  /// BLE Characteristic UUID for writing.
  static const String writeCharacteristicUuid =
      '412f2141-6265-4a01-b7b6-5c01b1f0eb7b';

  /// Maximum message size (64KB).
  static const int maxMessageSize = 64 * 1024;

  /// Chunk a message for BLE transmission.
  ///
  /// Each chunk is: `[batchIndex(2 bytes) || data || isLast(1 byte)]`
  /// The data is DEFLATE-compressed before chunking.
  static List<Uint8List> chunkMessage(Uint8List data, int mtu) {
    // Compress with DEFLATE
    final compressed = _deflateCompress(data);

    // Each chunk has 2 bytes batch index + 1 byte isLast flag
    final chunkDataSize = mtu - 3;
    if (chunkDataSize <= 0) {
      throw ArgumentError('MTU too small: $mtu');
    }

    final chunks = <Uint8List>[];
    var offset = 0;
    var batchIndex = 0;

    while (offset < compressed.length) {
      final end = (offset + chunkDataSize).clamp(0, compressed.length);
      final isLast = end >= compressed.length;
      final chunkData = compressed.sublist(offset, end);

      final chunk = Uint8List(2 + chunkData.length + 1);
      chunk[0] = (batchIndex >> 8) & 0xFF;
      chunk[1] = batchIndex & 0xFF;
      chunk.setRange(2, 2 + chunkData.length, chunkData);
      chunk[chunk.length - 1] = isLast ? 1 : 0;

      chunks.add(chunk);
      offset = end;
      batchIndex++;
    }

    return chunks;
  }

  /// Reassemble chunks into the original message.
  static Uint8List reassembleChunks(List<Uint8List> chunks) {
    // Sort by batch index
    chunks.sort((a, b) {
      final indexA = (a[0] << 8) | a[1];
      final indexB = (b[0] << 8) | b[1];
      return indexA.compareTo(indexB);
    });

    // Extract data from each chunk (skip 2-byte index and 1-byte isLast)
    final dataChunks = <int>[];
    for (final chunk in chunks) {
      dataChunks.addAll(chunk.sublist(2, chunk.length - 1));
    }

    // Decompress
    return _deflateDecompress(Uint8List.fromList(dataChunks));
  }

  /// Determine role assignment: compare UUIDs, higher = server.
  static bool isServer(String myUuid, String peerUuid) {
    return myUuid.compareTo(peerUuid) > 0;
  }

  static Uint8List _deflateCompress(Uint8List data) {
    final codec = ZLibCodec(raw: true);
    return Uint8List.fromList(codec.encode(data));
  }

  static Uint8List _deflateDecompress(Uint8List data) {
    final codec = ZLibCodec(raw: true);
    return Uint8List.fromList(codec.decode(data));
  }
}
