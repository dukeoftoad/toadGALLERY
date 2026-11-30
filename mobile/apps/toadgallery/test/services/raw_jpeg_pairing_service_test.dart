import "package:flutter_test/flutter_test.dart";
import "package:toadgallery/services/raw_jpeg_pairing_service.dart";

RawJpegPairEntry _entry(
  String key,
  String fileName, {
  String collectionKey = "c1",
}) {
  return RawJpegPairEntry(
    key: key,
    fileName: fileName,
    collectionKey: collectionKey,
  );
}

void main() {
  test("pairs RAW with JPEG by normalized name within the same collection", () {
    final result = groupRawJpegPairs([
      _entry("j1", "IMG_001.jpg"),
      _entry("r1", "IMG_001.dng"),
      _entry("r2", "IMG_002.dng"),
    ]);
    expect(result.hiddenKeys, {"j1"});
    expect(result.representativeToTwin["r1"], "j1");
    expect(result.twinToRepresentative["j1"], "r1");
    expect(result.hiddenKeys.contains("r2"), isFalse);
  });

  test("matches camera-app names with a trailing _raw suffix", () {
    final result = groupRawJpegPairs([
      _entry("j1", "20260101_120000.jpg"),
      _entry("r1", "20260101_120000_raw.dng"),
    ]);
    expect(result.hiddenKeys, {"j1"});
    expect(result.representativeToTwin["r1"], "j1");
  });

  test("matching is case-insensitive", () {
    final result = groupRawJpegPairs([
      _entry("j1", "IMG_001.JPG"),
      _entry("r1", "img_001.DNG"),
    ]);
    expect(result.hiddenKeys, {"j1"});
  });

  test("does not pair files across collections", () {
    final result = groupRawJpegPairs([
      _entry("j1", "IMG_001.jpg", collectionKey: "c1"),
      _entry("r1", "IMG_001.dng", collectionKey: "c2"),
    ]);
    expect(result.hiddenKeys, isEmpty);
    expect(result.representativeToTwin, isEmpty);
  });

  test("does not pair two JPEGs or two RAWs of the same name", () {
    final result = groupRawJpegPairs([
      _entry("j1", "IMG_001.jpg"),
      _entry("j2", "IMG_001.jpeg"),
      _entry("r1", "IMG_002.dng"),
      _entry("r2", "IMG_002.arw"),
    ]);
    // Same-named JPEG pair and same-named RAW pair have no RAW+JPEG twin.
    expect(result.hiddenKeys, isEmpty);
    expect(result.representativeToTwin, isEmpty);
  });

  test("ignores files that are neither RAW nor JPEG", () {
    final result = groupRawJpegPairs([
      _entry("v1", "VID_001.mp4"),
      _entry("j1", "IMG_001.jpg"),
      _entry("x1", "notes.txt"),
    ]);
    expect(result.hiddenKeys, isEmpty);
    expect(result.representativeToTwin, isEmpty);
  });

  test("normalizes names by stripping extension and _raw suffix", () {
    expect(normalizeRawJpegPairName("IMG_001.dng"), "img_001");
    expect(normalizeRawJpegPairName("IMG_001.JPG"), "img_001");
    expect(normalizeRawJpegPairName("IMG_001_raw.dng"), "img_001");
    expect(normalizeRawJpegPairName("IMG_001-RAW.arw"), "img_001");
    expect(normalizeRawJpegPairName("raw"), "raw");
    expect(normalizeRawJpegPairName("noext"), "noext");
  });
}
