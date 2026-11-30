import "dart:async";
import "dart:collection";
import "dart:io";
import "dart:typed_data";

import 'package:logging/logging.dart';
import 'package:toadgallery/core/configuration.dart';
import 'package:toadgallery/models/file/file.dart';
import 'package:toadgallery/module/download/file.dart';
import 'package:toadgallery/utils/image_util.dart';
import 'package:toadgallery/utils/raw/raw_tiff.dart';

final _logger = Logger("RawPreviewUtil");

/// In-memory cache of the most recently extracted RAW previews. Embedded
/// previews are typically 0.5-4 MB, so a tiny LRU keeps repeat renders (grid
/// tile -> detail page) cheap without ballooning memory.
final LinkedHashMap<String, Uint8List> _inMemoryPreviewCache =
    LinkedHashMap<String, Uint8List>();
const int _inMemoryCacheLimit = 3;
final Map<String, Future<Uint8List?>> _inFlightExtractions = {};

/// Returns a decodable JPEG preview for a camera RAW file, or null when the
/// container does not carry an embedded preview.
///
/// Results are cached on disk (temp directory) and in memory, keyed by the
/// file's identity and size, so extraction happens at most once per file.
Future<Uint8List?> getRawPreviewForEnteFile(EnteFile file) async {
  if (!isRawImageFileName(file.displayName)) {
    return null;
  }
  final cacheKey = _previewCacheKey(file);
  if (cacheKey == null) return null;

  final cached = _inMemoryPreviewCache[cacheKey];
  if (cached != null) {
    // Refresh LRU order.
    _inMemoryPreviewCache.remove(cacheKey);
    _inMemoryPreviewCache[cacheKey] = cached;
    return cached;
  }

  final pending = _inFlightExtractions[cacheKey];
  if (pending != null) {
    return pending;
  }

  final future = _extractAndCache(file, cacheKey);
  _inFlightExtractions[cacheKey] = future;
  try {
    return await future;
  } finally {
    // The removed entry is the future awaited above; discarding it is
    // intentional, so wrap it to satisfy unawaited_futures.
    unawaited(_inFlightExtractions.remove(cacheKey));
  }
}

Future<Uint8List?> _extractAndCache(EnteFile file, String cacheKey) async {
  final File? diskCacheFile = _diskCacheFile(cacheKey);
  if (diskCacheFile != null && await diskCacheFile.exists()) {
    try {
      final Uint8List data = await diskCacheFile.readAsBytes();
      _putInMemoryCache(cacheKey, data);
      return data;
    } catch (e, s) {
      _logger.warning("Failed to read cached RAW preview", e, s);
    }
  }

  try {
    final File? rawFile = await getFile(file, isOrigin: true);
    if (rawFile == null || !await rawFile.exists()) {
      return null;
    }
    final Uint8List bytes = await rawFile.readAsBytes();
    final RawPreviewExtraction? extraction = extractEmbeddedRawPreview(bytes);
    if (extraction == null) {
      _logger.info(
        "No embedded JPEG preview found in RAW file ${file.displayName}",
      );
      return null;
    }
    final Uint8List preview = Uint8List.fromList(
      extraction.jpegBytes,
    );
    _putInMemoryCache(cacheKey, preview);
    final File? cacheFile = _diskCacheFile(cacheKey);
    if (cacheFile != null) {
      unawaited(unawaitedWrite(cacheFile, preview));
    }
    _logger.info(
      "Extracted ${preview.length}B RAW preview (${extraction.source}) for ${file.displayName}",
    );
    return preview;
  } catch (e, s) {
    _logger.warning("Failed to extract RAW preview for ${file.displayName}", e, s);
    return null;
  }
}

void _putInMemoryCache(String key, Uint8List data) {
  _inMemoryPreviewCache.remove(key);
  _inMemoryPreviewCache[key] = data;
  while (_inMemoryPreviewCache.length > _inMemoryCacheLimit) {
    _inMemoryPreviewCache.remove(_inMemoryPreviewCache.keys.first);
  }
}

/// Loads encoded image bytes suitable for histogram computation: the embedded
/// JPEG preview for RAW files, otherwise the origin file itself (bounded to
/// 64 MB to avoid pathological memory use).
Future<Uint8List?> loadHistogramSourceBytes(EnteFile file) async {
  try {
    if (isRawImageFileName(file.displayName)) {
      return await getRawPreviewForEnteFile(file);
    }
    final File? originFile = await getFile(file, isOrigin: true);
    if (originFile == null || !await originFile.exists()) {
      return null;
    }
    try {
      final int fileSize = await originFile.length();
      if (fileSize > 64 * 1024 * 1024) {
        return null;
      }
      return await originFile.readAsBytes();
    } finally {
      // getFile materializes temporary files on iOS for remote downloads.
      if (!file.isRemoteOnlyFile && Platform.isIOS) {
        originFile.delete().ignore();
      }
    }
  } catch (e, s) {
    _logger.warning(
      "Failed to load histogram source for ${file.displayName}",
      e,
      s,
    );
    return null;
  }
}

String? _previewCacheKey(EnteFile file) {
  final String? identity =
      file.generatedID?.toString() ??
      file.localID?.toString() ??
      file.uploadedFileID?.toString();
  if (identity == null || identity.isEmpty) {
    return null;
  }
  return "raw-preview-$identity";
}

File? _diskCacheFile(String cacheKey) {
  try {
    final String tempDirectory = Configuration.instance.getTempDirectory();
    return File("$tempDirectory/$cacheKey.jpg");
  } catch (e) {
    // Configuration may not be initialized in tests.
    return null;
  }
}

// Small helper so cache write failures never block the render path.
Future<void> unawaitedWrite(File file, List<int> bytes) async {
  try {
    await file.writeAsBytes(bytes, flush: false);
  } catch (e, s) {
    _logger.warning("Failed to persist RAW preview cache", e, s);
  }
}
