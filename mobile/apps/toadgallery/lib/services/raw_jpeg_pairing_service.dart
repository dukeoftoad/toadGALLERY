import "package:logging/logging.dart";
import "package:toadgallery/models/file/file.dart";
import "package:toadgallery/utils/image_util.dart";

final _logger = Logger("RawJpegPairingService");

/// Pure representation of a file for pair matching, so the grouping logic can
/// be unit-tested without constructing full EnteFile objects.
class RawJpegPairEntry {
  final String key;
  final String fileName;
  final String? collectionKey;

  const RawJpegPairEntry({
    required this.key,
    required this.fileName,
    required this.collectionKey,
  });

  bool get isRaw => isRawImageFileName(fileName);
  bool get isJpeg => isJpegImageFileName(fileName);
}

/// Result of pair matching over a list of entries.
class RawJpegPairGroupingResult {
  /// Keys of files that should be hidden from galleries because their
  /// RAW/JPEG twin is already visible.
  final Set<String> hiddenKeys;

  /// representative key -> its (first) twin key.
  final Map<String, String> representativeToTwin;

  /// twin key -> representative key.
  final Map<String, String> twinToRepresentative;

  const RawJpegPairGroupingResult({
    required this.hiddenKeys,
    required this.representativeToTwin,
    required this.twinToRepresentative,
  });

  factory RawJpegPairGroupingResult.empty() => const RawJpegPairGroupingResult(
    hiddenKeys: {},
    representativeToTwin: {},
    twinToRepresentative: {},
  );
}

/// Normalizes a file name for pair matching: strips the extension, lowercases
/// and removes a trailing `_raw` / `-raw` suffix that some camera apps append
/// to the RAW side of a pair (e.g. `IMG_001.jpg` + `IMG_001_raw.dng`).
String normalizeRawJpegPairName(String fileName) {
  final int dotIndex = fileName.lastIndexOf(".");
  String baseName =
      dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
  baseName = baseName.trim().toLowerCase();
  const suffixes = ["-raw", "_raw", " raw"];
  for (final suffix in suffixes) {
    if (baseName.endsWith(suffix) && baseName.length > suffix.length) {
      baseName = baseName.substring(0, baseName.length - suffix.length);
      break;
    }
  }
  return baseName;
}

/// Groups entries into RAW+JPEG pairs.
///
/// Within each group the first RAW file (in input order) becomes the
/// representative; every JPEG twin and any additional same-named RAW files are
/// marked hidden so galleries show a single card per capture.
RawJpegPairGroupingResult groupRawJpegPairs(List<RawJpegPairEntry> entries) {
  // groupKey -> representative/twins.
  final Map<String, List<RawJpegPairEntry>> groups = {};
  for (final entry in entries) {
    if (!entry.isRaw && !entry.isJpeg) continue;
    final String name = normalizeRawJpegPairName(entry.fileName);
    if (name.isEmpty) continue;
    final String groupKey = "${entry.collectionKey ?? ""}|$name";
    groups.putIfAbsent(groupKey, () => []).add(entry);
  }

  final hiddenKeys = <String>{};
  final representativeToTwin = <String, String>{};
  final twinToRepresentative = <String, String>{};

  for (final group in groups.values) {
    final raws = group.where((entry) => entry.isRaw).toList();
    final jpegs = group.where((entry) => entry.isJpeg).toList();
    if (raws.isEmpty || jpegs.isEmpty) continue;

    final RawJpegPairEntry representative = raws.first;
    final RawJpegPairEntry twin = jpegs.first;

    for (final entry in group) {
      if (identical(entry, representative)) continue;
      hiddenKeys.add(entry.key);
      twinToRepresentative[entry.key] = representative.key;
    }
    representativeToTwin[representative.key] = twin.key;
  }

  return RawJpegPairGroupingResult(
    hiddenKeys: hiddenKeys,
    representativeToTwin: representativeToTwin,
    twinToRepresentative: twinToRepresentative,
  );
}

/// Per-gallery pair index. Galleries (main, albums, trash, ...) register the
/// file list they are rendering; the registry keeps the most recent indexes so
/// the viewer and details sheet can resolve twins regardless of which gallery
/// the user navigated from.
class _PairIndex {
  final String scopeTag;
  final RawJpegPairGroupingResult result;
  final Map<String, EnteFile> filesByKey;

  const _PairIndex(this.scopeTag, this.result, this.filesByKey);
}

class RawJpegPairingService {
  static final RawJpegPairingService instance = RawJpegPairingService._();

  RawJpegPairingService._();

  static const int _maxRegisteredIndexes = 8;
  final List<_PairIndex> _indexes = [];

  /// Rebuilds the pair index for a gallery from its full file list.
  void registerFiles(List<EnteFile> files, {String scopeTag = "default"}) {
    final filesByKey = <String, EnteFile>{};
    final entries = <RawJpegPairEntry>[];
    for (final file in files) {
      final String? key = pairKeyOf(file);
      if (key == null || filesByKey.containsKey(key)) continue;
      filesByKey[key] = file;
      entries.add(
        RawJpegPairEntry(
          key: key,
          fileName: file.displayName,
          collectionKey: _collectionKeyOf(file),
        ),
      );
    }
    _indexes.removeWhere((index) => index.scopeTag == scopeTag);
    _indexes.add(_PairIndex(scopeTag, groupRawJpegPairs(entries), filesByKey));
    while (_indexes.length > _maxRegisteredIndexes) {
      _indexes.removeAt(0);
    }
  }

  /// Removes the file and its pair links from all indexes (e.g. on deletion).
  void forgetFile(EnteFile file) {
    final String? key = pairKeyOf(file);
    if (key == null) return;
    for (final index in _indexes) {
      index.filesByKey.remove(key);
      index.result.hiddenKeys.remove(key);
      index.result.representativeToTwin.remove(key);
      index.result.twinToRepresentative.remove(key);
    }
  }

  /// Returns the paired RAW/JPEG twin for [file], or null when the file is
  /// not part of a pair in any recently registered gallery.
  EnteFile? pairedTwinOf(EnteFile file) {
    final String? key = pairKeyOf(file);
    if (key == null) return null;
    for (final index in _indexes.reversed) {
      final String? twinKey = _twinKeyOf(index.result, key);
      if (twinKey != null) {
        final EnteFile? twin = index.filesByKey[twinKey];
        if (twin != null) return twin;
      }
    }
    return null;
  }

  /// Whether [file] is hidden from galleries because its pair representative
  /// is shown instead.
  bool isHiddenPairTwin(EnteFile file) {
    final String? key = pairKeyOf(file);
    if (key == null) return false;
    for (final index in _indexes.reversed) {
      if (index.filesByKey.containsKey(key) &&
          index.result.hiddenKeys.contains(key)) {
        return true;
      }
    }
    return false;
  }

  /// Filters [files] down to gallery-visible files, dropping pair twins,
  /// using the pair index registered for [scopeTag]. Order is preserved.
  List<EnteFile> filterPairedJpegTwins(
    List<EnteFile> files, {
    required String scopeTag,
  }) {
    final _PairIndex? index = _indexForScope(scopeTag);
    if (index == null) return files;
    final hidden = index.result.hiddenKeys;
    if (hidden.isEmpty) return files;
    return files.where((file) {
      final String? key = pairKeyOf(file);
      return key == null || !hidden.contains(key);
    }).toList();
  }

  _PairIndex? _indexForScope(String scopeTag) {
    for (final index in _indexes) {
      if (index.scopeTag == scopeTag) return index;
    }
    return null;
  }

  String? _twinKeyOf(RawJpegPairGroupingResult result, String key) {
    return result.representativeToTwin[key] ?? result.twinToRepresentative[key];
  }

  String? _collectionKeyOf(EnteFile file) {
    final int? collectionID = file.collectionID;
    if (collectionID != null) return "c$collectionID";
    final String? folder = file.deviceFolder;
    if (folder != null && folder.isNotEmpty) return "f$folder";
    return null;
  }
}

/// Stable identity for pair matching across gallery reloads.
String? pairKeyOf(EnteFile file) {
  final int? generatedID = file.generatedID;
  if (generatedID != null) return "g$generatedID";
  final String? localID = file.localID;
  if (localID != null && localID.isNotEmpty) return "l$localID";
  final int? uploadedFileID = file.uploadedFileID;
  if (uploadedFileID != null) return "u$uploadedFileID";
  return null;
}
