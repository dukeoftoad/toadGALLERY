import "dart:collection";
import "dart:typed_data";
import "dart:ui" as ui;

import "package:flutter/material.dart";

/// A luminance-weighted RGB histogram computed from RGBA image bytes.
class ImageHistogramData {
  final Int32List red;
  final Int32List green;
  final Int32List blue;
  final Int32List luma;
  final int sampleCount;

  const ImageHistogramData._(
    this.red,
    this.green,
    this.blue,
    this.luma,
    this.sampleCount,
  );

  static const int bins = 256;
}

/// Computes an RGB + luma histogram from straight RGBA pixel data.
/// Pure function so it can be unit-tested without Flutter bindings.
ImageHistogramData? computeImageHistogramFromRgba(Uint8List rgba) {
  if (rgba.lengthInBytes < 4) return null;
  final int pixelCount = rgba.lengthInBytes ~/ 4;
  final Int32List red = Int32List(ImageHistogramData.bins);
  final Int32List green = Int32List(ImageHistogramData.bins);
  final Int32List blue = Int32List(ImageHistogramData.bins);
  final Int32List luma = Int32List(ImageHistogramData.bins);
  for (int i = 0; i < pixelCount; i++) {
    final int index = i * 4;
    final int r = rgba[index];
    final int g = rgba[index + 1];
    final int b = rgba[index + 2];
    final int a = rgba[index + 3];
    if (a == 0) continue;
    red[r]++;
    green[g]++;
    blue[b]++;
    // Rec.601 luma, close enough for a preview histogram.
    luma[(r * 299 + g * 587 + b * 114) ~/ 1000]++;
  }
  return ImageHistogramData._(red, green, blue, luma, pixelCount);
}

/// Memoized histogram computation from encoded image bytes (JPEG/PNG/...).
/// Keeps a tiny LRU so scrolling through the details sheet stays smooth.
/// Pass `useCache: false` for bytes that change repeatedly (e.g. live
/// histogram refreshes inside the photo editor).
Future<ImageHistogramData?> computeImageHistogramFromBytes(
  Uint8List bytes, {
  String? cacheKey,
  bool useCache = true,
}) {
  if (bytes.isEmpty) {
    return Future.value(null);
  }
  final String key = cacheKey ?? "len-${bytes.length}";
  if (useCache) {
    final pending = _inFlightComputations[key];
    if (pending != null) return pending;
    final cached = _computedHistogramCache[key];
    if (cached != null) {
      _computedHistogramCache.remove(key);
      _computedHistogramCache[key] = cached;
      return Future.value(cached);
    }
  }
  final future = _compute(bytes).then((data) {
    if (useCache && data != null) {
      _computedHistogramCache.remove(key);
      _computedHistogramCache[key] = data;
      while (_computedHistogramCache.length > _computedCacheLimit) {
        _computedHistogramCache.remove(_computedHistogramCache.keys.first);
      }
    }
    return data;
  });
  if (useCache) {
    _inFlightComputations[key] = future;
    future.whenComplete(() => _inFlightComputations.remove(key));
  }
  return future;
}

const int _computedCacheLimit = 4;
final LinkedHashMap<String, ImageHistogramData> _computedHistogramCache =
    LinkedHashMap<String, ImageHistogramData>();
final Map<String, Future<ImageHistogramData?>> _inFlightComputations = {};

Future<ImageHistogramData?> _compute(Uint8List bytes) async {
  try {
    const int targetWidth = 256;
    final ui.Codec codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: targetWidth,
    );
    final ui.FrameInfo frame = await codec.getNextFrame();
    final ui.Image image = frame.image;
    try {
      ByteData? pixelData;
      try {
        pixelData = await image.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        );
      } catch (_) {
        pixelData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      }
      if (pixelData == null) return null;
      return computeImageHistogramFromRgba(
        pixelData.buffer.asUint8List(),
      );
    } finally {
      image.dispose();
    }
  } catch (_) {
    return null;
  }
}

/// Renders a histogram as an additive RGB overlay with a luma outline.
class ImageHistogramView extends StatelessWidget {
  final ImageHistogramData? data;
  final double height;

  const ImageHistogramView({super.key, this.data, this.height = 72});

  @override
  Widget build(BuildContext context) {
    final histogram = data;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _HistogramPainter(histogram)),
    );
  }
}

class _HistogramPainter extends CustomPainter {
  final ImageHistogramData? data;

  const _HistogramPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final histogram = data;
    // Faint grid background.
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    for (int i = 1; i < 4; i++) {
      final double x = size.width * i / 4;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      gridPaint,
    );

    if (histogram == null || histogram.sampleCount == 0) {
      return;
    }

    canvas.saveLayer(
      Offset.zero & size,
      Paint()..blendMode = BlendMode.srcOver,
    );
    _drawChannel(canvas, size, histogram.red, const Color(0xD6FF5252));
    _drawChannel(canvas, size, histogram.green, const Color(0xD666E06E));
    _drawChannel(canvas, size, histogram.blue, const Color(0xD64D8BF5));
    canvas.restore();

    _drawLumaOutline(canvas, size, histogram.luma);
  }

  void _drawChannel(
    Canvas canvas,
    Size size,
    Int32List channel,
    Color color,
  ) {
    final int peak = _peak(channel);
    if (peak == 0) return;
    final path = Path()..moveTo(0, size.height);
    final int bins = channel.length;
    for (int i = 0; i < bins; i++) {
      final double x = size.width * i / (bins - 1);
      final double y =
          size.height - (channel[i] / peak).clamp(0.0, 1.0) * size.height;
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.close();
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..blendMode = BlendMode.plus;
    canvas.drawPath(path, fillPaint);
  }

  void _drawLumaOutline(Canvas canvas, Size size, Int32List luma) {
    final int peak = _peak(luma);
    if (peak == 0) return;
    final path = Path();
    final int bins = luma.length;
    for (int i = 0; i < bins; i++) {
      final double x = size.width * i / (bins - 1);
      final double y =
          size.height - (luma[i] / peak).clamp(0.0, 1.0) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawPath(path, paint);
  }

  int _peak(Int32List channel) {
    int peak = 0;
    for (int i = 0; i < channel.length; i++) {
      if (channel[i] > peak) peak = channel[i];
    }
    return peak;
  }

  @override
  bool shouldRepaint(covariant _HistogramPainter oldDelegate) =>
      !identical(oldDelegate.data, data);
}

/// Convenience widget: computes a histogram from encoded image bytes and
/// renders it, with graceful placeholders for loading/unavailable states.
class ImageHistogramFromBytes extends StatelessWidget {
  final Uint8List? bytes;
  final String? cacheKey;
  final double height;
  final Widget? loadingPlaceholder;

  const ImageHistogramFromBytes({
    super.key,
    required this.bytes,
    this.cacheKey,
    this.height = 72,
    this.loadingPlaceholder,
  });

  @override
  Widget build(BuildContext context) {
    final Uint8List? sourceBytes = bytes;
    if (sourceBytes == null || sourceBytes.isEmpty) {
      return loadingPlaceholder ?? _emptyHistogram();
    }
    return FutureBuilder<ImageHistogramData?>(
      future: computeImageHistogramFromBytes(sourceBytes, cacheKey: cacheKey),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return loadingPlaceholder ?? _emptyHistogram();
        }
        return ImageHistogramView(data: snapshot.data, height: height);
      },
    );
  }

  Widget _emptyHistogram() {
    return ImageHistogramView(data: null, height: height);
  }
}
