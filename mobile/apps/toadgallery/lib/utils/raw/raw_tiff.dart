import "dart:math" show min;
import "dart:typed_data";

/// Pure-Dart TIFF/RAW container parser that extracts an embedded JPEG preview
/// from camera RAW files (DNG, ARW, NEF, ORF, RAF, RW2, ...).
///
/// Flutter cannot decode camera RAW data natively, but almost every camera
/// embeds a ready-to-decode JPEG (full-size preview and/or thumbnail) inside
/// the RAW container. This parser walks the TIFF IFD tree and returns the
/// largest decodable JPEG blob it can find, so the rest of the app can render
/// RAW files with a regular `MemoryImage`.
///
/// This file is intentionally dependency-free (dart:typed_data only) so it can
/// be unit-tested without Flutter bindings.
class RawPreviewExtraction {
  final Uint8List jpegBytes;
  final String source;
  final int width;
  final int height;

  const RawPreviewExtraction._(
    this.jpegBytes,
    this.source,
    this.width,
    this.height,
  );
}

const int _tiffLittleEndianMagic = 0x4949; // "II"
const int _tiffBigEndianMagic = 0x4D4D; // "MM"
const int _tiffStandardMagicNumber = 42;

const int _tagCompression = 259;
const int _tagImageWidth = 256;
const int _tagImageLength = 257;
const int _tagStripOffsets = 273;
const int _tagStripByteCounts = 279;
const int _tagSubIFDs = 330;
const int _tagJpegInterchangeFormat = 513; // PreviewImageStart
const int _tagJpegInterchangeFormatLength = 514; // PreviewImageLength
const int _tagTileOffsets = 324;
const int _tagTileByteCounts = 325;

const int _compressionOldJpeg = 6;
const int _compressionNewJpeg = 7;

const int _maxEmbeddedPreviewBytes = 64 * 1024 * 1024;

/// Extracts the best embedded JPEG preview from RAW file bytes.
///
/// Returns null when the container is not TIFF-based or no decodable JPEG
/// could be located.
RawPreviewExtraction? extractEmbeddedRawPreview(Uint8List bytes) {
  if (bytes.length < 8) return null;
  final int endianTag = (bytes[0] << 8) | bytes[1];
  final bool littleEndian;
  if (endianTag == _tiffLittleEndianMagic) {
    littleEndian = true;
  } else if (endianTag == _tiffBigEndianMagic) {
    littleEndian = false;
  } else {
    return null;
  }
  final reader = _TiffReader(bytes, littleEndian);
  if (reader.readUint16(2) != _tiffStandardMagicNumber) {
    return null;
  }
  final int ifd0Offset = reader.readUint32(4);
  if (!_TiffReader.isValidOffset(ifd0Offset, bytes.length)) {
    return null;
  }

  _Candidate? best;
  final visitedIfdOffsets = <int>{};

  // Depth-first over IFD0 and all SubIFDs.
  final pendingIfdOffsets = <int>[ifd0Offset];
  while (pendingIfdOffsets.isNotEmpty) {
    final int ifdOffset = pendingIfdOffsets.removeLast();
    if (visitedIfdOffsets.contains(ifdOffset)) continue;
    visitedIfdOffsets.add(ifdOffset);

    final _Ifd? ifd = reader.readIfd(ifdOffset);
    if (ifd == null) continue;

    final candidate = _candidateFromIfd(reader, ifd);
    if (candidate != null && (best == null || candidate.score > best.score)) {
      best = candidate;
    }

    final List<int> subIfdOffsets = ifd.uint32Values(_tagSubIFDs, reader);
    for (final int subIfdOffset in subIfdOffsets) {
      if (_TiffReader.isValidOffset(subIfdOffset, bytes.length)) {
        pendingIfdOffsets.add(subIfdOffset);
      }
    }
  }

  if (best == null) return null;
  return RawPreviewExtraction._(
    best.jpegBytes,
    best.source,
    best.width,
    best.height,
  );
}

class _Candidate {
  final Uint8List jpegBytes;
  final String source;
  final int width;
  final int height;

  const _Candidate(this.jpegBytes, this.source, this.width, this.height);

  double get score {
    final int area = width * height;
    if (area > 0) return area.toDouble();
    return jpegBytes.length.toDouble();
  }
}

_Candidate? _candidateFromIfd(_TiffReader reader, _Ifd ifd) {
  final Uint8List bytes = reader.bytes;
  final int fileSize = bytes.length;

  // 1. Classic preview: JPEGInterchangeFormat / JPEGInterchangeFormatLength.
  final int? previewStart = ifd.uint32Value(_tagJpegInterchangeFormat, reader);
  final int? previewLength = ifd.uint32Value(
    _tagJpegInterchangeFormatLength,
    reader,
  );
  if (previewStart != null && previewLength != null && previewLength > 0) {
    final Uint8List? jpeg = _readJpegBlob(bytes, previewStart, previewLength);
    if (jpeg != null) {
      return _Candidate(
        jpeg,
        "preview-image",
        ifd.uint32Value(_tagImageWidth, reader) ?? 0,
        ifd.uint32Value(_tagImageLength, reader) ?? 0,
      );
    }
  }

  // 2. JPEG-compressed strips/tiles (DNG SubIFDs, old-style JPEG main IFD).
  final int? compression = ifd.uint16Value(_tagCompression, reader);
  if (compression != _compressionNewJpeg &&
      compression != _compressionOldJpeg) {
    return null;
  }
  final Uint8List? jpeg = _readStripsOrTiles(reader, ifd);
  if (jpeg == null) return null;
  return _Candidate(
    jpeg,
    "jpeg-compressed-ifd",
    ifd.uint32Value(_tagImageWidth, reader) ?? 0,
    ifd.uint32Value(_tagImageLength, reader) ?? 0,
  );
}

class _Ifd {
  final int offset;
  final Map<int, _IfdEntry> entries;

  const _Ifd(this.offset, this.entries);
}

class _IfdEntry {
  final int tag;
  final int type;
  final int count;
  final int valueOffset; // absolute offset of the value area

  const _IfdEntry(this.tag, this.type, this.count, this.valueOffset);
}

class _TiffReader {
  final Uint8List bytes;
  final bool littleEndian;

  const _TiffReader(this.bytes, this.littleEndian);

  static bool isValidOffset(int offset, int length) =>
      offset >= 0 && offset < length;

  bool _inBounds(int offset, int byteCount) =>
      offset >= 0 && byteCount >= 0 && offset + byteCount <= bytes.length;

  int readUint16(int offset) {
    if (!_inBounds(offset, 2)) return 0;
    return littleEndian
        ? bytes[offset] | (bytes[offset + 1] << 8)
        : (bytes[offset] << 8) | bytes[offset + 1];
  }

  int readUint32(int offset) {
    if (!_inBounds(offset, 4)) return 0;
    final int b0 = bytes[offset];
    final int b1 = bytes[offset + 1];
    final int b2 = bytes[offset + 2];
    final int b3 = bytes[offset + 3];
    return littleEndian
        ? b0 | (b1 << 8) | (b2 << 16) | (b3 << 24)
        : (b0 << 24) | (b1 << 16) | (b2 << 8) | b3;
  }

  _Ifd? readIfd(int offset) {
    if (!_inBounds(offset, 2)) return null;
    final int entryCount = readUint16(offset);
    // Guard against corrupted counts: each entry is 12 bytes.
    if (entryCount == 0 || !_inBounds(offset + 2, entryCount * 12)) {
      return null;
    }
    final entries = <int, _IfdEntry>{};
    int entryOffset = offset + 2;
    for (int i = 0; i < entryCount; i++) {
      final int tag = readUint16(entryOffset);
      final int type = readUint16(entryOffset + 2);
      final int count = readUint32(entryOffset + 4);
      final int typeSize = _typeSize(type);
      if (typeSize > 0 && count > 0) {
        final int valueSize = typeSize * count;
        final int valueOffset = valueSize <= 4
            ? entryOffset + 8
            : readUint32(entryOffset + 8);
        if (_inBounds(valueOffset, valueSize)) {
          entries[tag] = _IfdEntry(tag, type, count, valueOffset);
        }
      }
      entryOffset += 12;
    }
    return _Ifd(offset, entries);
  }

  int? uint16Value(int tag, _Ifd ifd) {
    final entry = ifd.entries[tag];
    if (entry == null || entry.count == 0) return null;
    return readUint16(entry.valueOffset);
  }

  int? uint32Value(int tag, _Ifd ifd) {
    final entry = ifd.entries[tag];
    if (entry == null || entry.count == 0) return null;
    switch (entry.type) {
      case 3: // SHORT
        return readUint16(entry.valueOffset);
      case 4: // LONG
        return readUint32(entry.valueOffset);
      default:
        return null;
    }
  }

  List<int> uint32Values(int tag, _Ifd ifd) {
    final entry = ifd.entries[tag];
    if (entry == null || entry.count == 0) return const [];
    final values = <int>[];
    for (int i = 0; i < entry.count && i < 64; i++) {
      switch (entry.type) {
        case 3: // SHORT
          values.add(readUint16(entry.valueOffset + i * 2));
          break;
        case 4: // LONG
          values.add(readUint32(entry.valueOffset + i * 4));
          break;
        default:
          return const [];
      }
    }
    return values;
  }
}

int _typeSize(int type) {
  switch (type) {
    case 1: // BYTE
    case 2: // ASCII
    case 6: // SBYTE
    case 7: // UNDEFINED
      return 1;
    case 3: // SHORT
    case 8: // SSHORT
      return 2;
    case 4: // LONG
    case 9: // SLONG
    case 11: // FLOAT
      return 4;
    case 5: // RATIONAL
    case 10: // SRATIONAL
    case 12: // DOUBLE
      return 8;
    default:
      return 0;
  }
}

Uint8List? _readJpegBlob(Uint8List bytes, int start, int length) {
  final int fileSize = bytes.length;
  if (length <= 0 || length > _maxEmbeddedPreviewBytes) return null;
  if (!_TiffReader.isValidOffset(start, fileSize)) return null;
  int safeLength = length;
  if (start + safeLength > fileSize) {
    safeLength = fileSize - start;
  }
  if (safeLength < 4) return null;
  if (bytes[start] != 0xFF || bytes[start + 1] != 0xD8) {
    return null;
  }
  final int eoiIndex = _findLastEndOfImage(bytes, start, start + safeLength);
  final int clippedEnd = eoiIndex >= 0 ? eoiIndex + 2 : start + safeLength;
  if (clippedEnd - start < 4) return null;
  return Uint8List.sublistView(bytes, start, clippedEnd);
}

Uint8List? _readStripsOrTiles(_TiffReader reader, _Ifd ifd) {
  final Uint8List bytes = reader.bytes;
  List<int> offsets = const [];
  List<int> counts = const [];
  for (final pair in const [
    (_tagStripOffsets, _tagStripByteCounts),
    (_tagTileOffsets, _tagTileByteCounts),
  ]) {
    final List<int> o = reader.uint32Values(pair.$1, ifd);
    final List<int> c = reader.uint32Values(pair.$2, ifd);
    if (o.isNotEmpty && c.length == o.length) {
      offsets = o;
      counts = c;
      break;
    }
  }
  if (offsets.isEmpty) return null;

  int totalBytes = 0;
  for (int i = 0; i < offsets.length; i++) {
    totalBytes += counts[i];
  }
  if (totalBytes <= 0 || totalBytes > _maxEmbeddedPreviewBytes) return null;

  final builder = BytesBuilder(copy: false);
  for (int i = 0; i < offsets.length; i++) {
    final int start = offsets[i];
    final int count = counts[i];
    if (count <= 0) continue;
    if (!_TiffReader.isValidOffset(start, bytes.length)) return null;
    final int end = min(start + count, bytes.length);
    if (end <= start) return null;
    builder.add(Uint8List.sublistView(bytes, start, end));
  }
  final Uint8List blob = builder.takeBytes();
  if (blob.length < 4 || blob[0] != 0xFF || blob[1] != 0xD8) return null;
  final int eoiIndex = _findLastEndOfImage(blob, 0, blob.length);
  if (eoiIndex < 0) return null;
  return blob;
}

/// Finds the last `FF D9` (EOI) marker inside [start, end) so truncated or
/// padded blobs still end at a decodable boundary.
int _findLastEndOfImage(Uint8List data, int start, int end) {
  final int safeEnd = min(end, data.length);
  for (int i = safeEnd - 2; i >= start; i--) {
    if (data[i] == 0xFF && data[i + 1] == 0xD9) {
      return i;
    }
  }
  return -1;
}
