import 'dart:typed_data';

import "package:flutter_test/flutter_test.dart";
import "package:toadgallery/utils/raw/raw_tiff.dart";

Uint8List _uint16(int v) {
  final b = ByteData(2)..setUint16(0, v, Endian.little);
  return b.buffer.asUint8List();
}

Uint8List _uint32(int v) {
  final b = ByteData(4)..setUint32(0, v, Endian.little);
  return b.buffer.asUint8List();
}

Uint8List _fakeJpeg({int length = 512}) {
  final builder = BytesBuilder();
  builder.add([0xFF, 0xD8]); // SOI
  builder.add(Uint8List(length - 4));
  builder.add([0xFF, 0xD9]); // EOI
  return builder.takeBytes();
}

void _addIfdEntry(
  BytesBuilder ifd,
  int tag,
  int type,
  int count,
  int value,
) {
  ifd.add(_uint16(tag));
  ifd.add(_uint16(type));
  ifd.add(_uint32(count));
  ifd.add(_uint32(value));
}

Uint8List _littleEndianHeader(int ifd0Offset) {
  final header = Uint8List(8);
  final data = ByteData.view(header.buffer);
  data.setUint16(0, 0x4949, Endian.little); // "II"
  data.setUint16(2, 42, Endian.little); // TIFF magic
  data.setUint32(4, ifd0Offset, Endian.little);
  return header;
}

void main() {
  test("returns null for non-TIFF bytes", () {
    final bytes = Uint8List.fromList([0x00, 0x01, 0x02, 0x03, 0x04]);
    expect(extractEmbeddedRawPreview(bytes), isNull);
  });

  test("returns null for truncated TIFF header", () {
    final bytes = Uint8List.fromList([0x49, 0x49]);
    expect(extractEmbeddedRawPreview(bytes), isNull);
  });

  test("extracts preview via JPEGInterchangeFormat tags", () {
    final jpeg = _fakeJpeg();
    // Layout: header (8 bytes) | jpeg blob | IFD0.
    final int ifd0Offset = 8 + jpeg.length;

    final ifd = BytesBuilder();
    ifd.add(_uint16(4)); // 4 entries
    _addIfdEntry(ifd, 513, 4, 1, 8); // PreviewImageStart
    _addIfdEntry(ifd, 514, 4, 1, jpeg.length); // PreviewImageLength
    _addIfdEntry(ifd, 256, 4, 1, 4000); // ImageWidth
    _addIfdEntry(ifd, 257, 4, 1, 3000); // ImageLength
    ifd.add(_uint16(0)); // next IFD = none

    final bytes = BytesBuilder()
      ..add(_littleEndianHeader(ifd0Offset))
      ..add(jpeg)
      ..add(ifd.takeBytes());

    final result = extractEmbeddedRawPreview(bytes.takeBytes());
    expect(result, isNotNull);
    expect(result!.source, "preview-image");
    expect(result.width, 4000);
    expect(result.height, 3000);
    expect(result.jpegBytes[0], 0xFF);
    expect(result.jpegBytes[1], 0xD8);
  });

  test("extracts JPEG-compressed SubIFD strips", () {
    final jpeg = _fakeJpeg();
    final strips = _fakeJpeg(length: 64);
    // Layout: header (8) | preview jpeg | mainIFD | subIFD | strips.
    final int mainIfdOffset = 8 + jpeg.length;
    // mainIFD: entry count (2) + 1 entry (12) + next-IFD (2) = 16 bytes.
    final int subIfdOffset = mainIfdOffset + 16;
    // subIFD: entry count (2) + 3 entries (36) + next-IFD (2) = 40 bytes.
    final int stripsOffset = subIfdOffset + 40;

    final mainIfd = BytesBuilder();
    mainIfd.add(_uint16(1)); // 1 entry
    _addIfdEntry(mainIfd, 330, 4, 1, subIfdOffset); // SubIFDs pointer
    mainIfd.add(_uint16(0));

    final subIfd = BytesBuilder();
    subIfd.add(_uint16(3)); // 3 entries
    _addIfdEntry(subIfd, 259, 3, 1, 7); // Compression = new JPEG
    _addIfdEntry(subIfd, 273, 4, 1, stripsOffset); // StripOffsets
    _addIfdEntry(subIfd, 279, 4, 1, strips.length); // StripByteCounts
    subIfd.add(_uint16(0));

    final bytes = BytesBuilder()
      ..add(_littleEndianHeader(mainIfdOffset))
      ..add(jpeg)
      ..add(mainIfd.takeBytes())
      ..add(subIfd.takeBytes())
      ..add(strips);

    final result = extractEmbeddedRawPreview(bytes.takeBytes());
    expect(result, isNotNull);
    expect(result!.source, "jpeg-compressed-ifd");
    expect(result.jpegBytes[0], 0xFF);
    expect(result.jpegBytes[1], 0xD8);
    expect(result.jpegBytes.length, strips.length);
  });

  test("clips preview blob at the last EOI marker", () {
    final builder = BytesBuilder();
    builder.add([0xFF, 0xD8]);
    builder.add(Uint8List(64));
    builder.add([0xFF, 0xD9]); // real EOI
    builder.add([0x00, 0x00, 0x00]); // padding junk
    final jpeg = builder.takeBytes();

    final ifd = BytesBuilder();
    ifd.add(_uint16(2)); // 2 entries
    _addIfdEntry(ifd, 513, 4, 1, 8); // PreviewImageStart
    _addIfdEntry(ifd, 514, 4, 1, jpeg.length); // declared length incl. padding
    ifd.add(_uint16(0));

    final int ifd0Offset = 8 + jpeg.length;
    final bytes = BytesBuilder()
      ..add(_littleEndianHeader(ifd0Offset))
      ..add(jpeg)
      ..add(ifd.takeBytes());

    final result = extractEmbeddedRawPreview(bytes.takeBytes());
    expect(result, isNotNull);
    expect(result!.jpegBytes.length, jpeg.length - 3);
    expect(result.jpegBytes[result.jpegBytes.length - 2], 0xFF);
    expect(result.jpegBytes[result.jpegBytes.length - 1], 0xD9);
  });
}
