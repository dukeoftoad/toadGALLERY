import "dart:async";
import 'dart:typed_data';

import "package:ente_strings/ente_strings.dart";
import 'package:flutter/material.dart';
import "package:toadgallery/ui/components/image_histogram_widget.dart";

/// Scope that lets the editor bars (tune / filter) ask the histogram overlay
/// to recompute after an adjustment changes the image, and lets one-tap tools
/// (e.g. auto-enhance) capture the editor's current output.
class EditorHistogramScope extends InheritedWidget {
  final void Function() requestRefresh;
  final Future<Uint8List?> Function()? captureCurrentImage;

  const EditorHistogramScope({
    super.key,
    required this.requestRefresh,
    this.captureCurrentImage,
    required super.child,
  });

  static EditorHistogramScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EditorHistogramScope>();

  @override
  bool updateShouldNotify(EditorHistogramScope oldWidget) => false;
}

/// Floating histogram panel for the photo editor. Shows the histogram of the
/// image currently being edited and refreshes (debounced) whenever
/// [EditorHistogramScope.requestRefresh] is triggered.
class EditorHistogramOverlay extends StatefulWidget {
  final Uint8List sourceBytes;
  final Future<Uint8List?> Function() captureCurrentImage;

  const EditorHistogramOverlay({
    super.key,
    required this.sourceBytes,
    required this.captureCurrentImage,
  });

  @override
  State<EditorHistogramOverlay> createState() =>
      EditorHistogramOverlayState();
}

class EditorHistogramOverlayState extends State<EditorHistogramOverlay> {
  ImageHistogramData? _data;
  Timer? _debounce;
  bool _capturing = false;
  bool _queuedAfterCapture = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _computeFromBytes(widget.sourceBytes);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _generation++;
    super.dispose();
  }

  /// Debounced refresh that captures the editor's current output and
  /// recomputes the histogram from it.
  void refresh() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _captureAndCompute);
  }

  Future<void> _captureAndCompute() async {
    if (_capturing) {
      _queuedAfterCapture = true;
      return;
    }
    _capturing = true;
    final int generation = ++_generation;
    try {
      final Uint8List? bytes = await widget.captureCurrentImage();
      if (bytes != null && bytes.isNotEmpty) {
        final ImageHistogramData? data =
            await computeImageHistogramFromBytes(bytes, useCache: false);
        if (mounted && generation == _generation) {
          setState(() => _data = data);
        }
      }
    } catch (_) {
      // Keep showing the last valid histogram on transient capture failures.
    } finally {
      _capturing = false;
      if (generation == _generation && _queuedAfterCapture && mounted) {
        _queuedAfterCapture = false;
        refresh();
      }
    }
  }

  Future<void> _computeFromBytes(Uint8List bytes) async {
    final ImageHistogramData? data = await computeImageHistogramFromBytes(
      bytes,
      cacheKey: "editor-source",
    );
    if (mounted && data != null && _data == null) {
      setState(() => _data = data);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: 148,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 4),
              child: Text(
                pendingTranslation("Histogram"),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70,
                ),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: ImageHistogramView(data: _data, height: 64),
            ),
          ],
        ),
      ),
    );
  }
}
