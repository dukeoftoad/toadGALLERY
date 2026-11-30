import 'dart:typed_data';

import "package:ente_strings/ente_strings.dart";
import 'package:ente_ui/components/loading_widget.dart';
import "package:exif_reader/exif_reader.dart";
import 'package:flutter/material.dart';
import 'package:toadgallery/models/file/file.dart';
import 'package:toadgallery/module/metadata/exif.dart';
import "package:toadgallery/theme/ente_theme.dart";
import "package:toadgallery/ui/components/image_histogram_widget.dart";
import "package:toadgallery/utils/image_util.dart";
import "package:toadgallery/utils/pending_translation.dart";
import "package:toadgallery/utils/raw/raw_preview.dart";

/// Structured EXIF inspector: histogram preview, decoded capture settings
/// (ISO, shutter speed, aperture, focal length, metering, flash, ...) and a
/// collapsible dump of every raw EXIF tag.
class ExifInfoDialog extends StatelessWidget {
  final EnteFile file;
  const ExifInfoDialog(this.file, {super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = getEnteTextTheme(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 560, maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(context.strings.exif, style: textTheme.h3Bold),
                      if (isRawImageFileName(file.displayName)) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).colorScheme.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            "RAW",
                            style: textTheme.tinyBold.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    file.displayName,
                    style: textTheme.smallMuted,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Flexible(
              child: Scrollbar(
                thumbVisibility: true,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: _getInfo(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _getInfo(BuildContext context) {
    return FutureBuilder<Map<String, IfdTag>>(
      future: getExif(file),
      builder: (BuildContext context, AsyncSnapshot<Map<String, IfdTag>> snapshot) {
        if (snapshot.connectionState != ConnectionState.done &&
            !snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: EnteLoadingWidget()),
          );
        }
        final Map<String, IfdTag> exif = snapshot.data ?? {};
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HistogramSection(file: file),
            const SizedBox(height: 16),
            if (exif.isNotEmpty) ...[
              _CaptureSettingsSection(exif: exif),
              const SizedBox(height: 16),
              _CameraAndLensSection(exif: exif),
              const SizedBox(height: 8),
              _AllTagsSection(exif: exif),
            ] else
              Text(context.strings.noExifData, style: getEnteTextTheme(context).smallMuted),
          ],
        );
      },
    );
  }
}

class _HistogramSection extends StatelessWidget {
  final EnteFile file;
  const _HistogramSection({required this.file});

  @override
  Widget build(BuildContext context) {
    final textTheme = getEnteTextTheme(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(pendingTranslation("Histogram"), style: textTheme.smallBold),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.all(6),
          child: FutureBuilder<Uint8List?>(
            future: loadHistogramSourceBytes(file),
            builder: (context, snapshot) {
              final Uint8List? bytes =
                  (snapshot.connectionState == ConnectionState.done)
                  ? snapshot.data
                  : null;
              return ImageHistogramFromBytes(
                bytes: bytes,
                cacheKey: file.tag,
                height: 84,
                loadingPlaceholder: const SizedBox(
                  height: 84,
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: getEnteTextTheme(context).smallBold,
    );
  }
}

class _CaptureSettingsSection extends StatelessWidget {
  final Map<String, IfdTag> exif;
  const _CaptureSettingsSection({required this.exif});

  @override
  Widget build(BuildContext context) {
    final rows = <_ExifRow>[];

    final int? iso = _intValue(exif, "EXIF ISOSpeedRatings");
    if (iso != null && iso > 0) {
      rows.add(_ExifRow(pendingTranslation("ISO"), "ISO $iso"));
    }
    final IfdTag? exposureTime = exif["EXIF ExposureTime"];
    if (exposureTime != null) {
      rows.add(
        _ExifRow(pendingTranslation("Shutter speed"), formatExifExposureTime(exposureTime)),
      );
    }
    final double? fNumber = _ratioDoubleValue(exif, "EXIF FNumber");
    if (fNumber != null && fNumber > 0) {
      rows.add(_ExifRow(pendingTranslation("Aperture"), "ƒ/${_trimNumber(fNumber)}"));
    }
    final double? focalLength = _ratioDoubleValue(exif, "EXIF FocalLength");
    if (focalLength != null && focalLength > 0) {
      rows.add(
        _ExifRow(pendingTranslation("Focal length"), "${_trimNumber(focalLength)}mm"),
      );
    }
    final int? focalLength35mm = _intValue(
      exif,
      "EXIF FocalLengthIn35mmFilm",
    );
    if (focalLength35mm != null && focalLength35mm > 0) {
      rows.add(
        _ExifRow(
          pendingTranslation("Focal length (35mm)"),
          "${focalLength35mm}mm",
        ),
      );
    }
    final double? exposureBias = _ratioDoubleValue(
      exif,
      "EXIF ExposureBiasValue",
    );
    if (exposureBias != null) {
      final String sign = exposureBias > 0 ? "+" : "";
      rows.add(
        _ExifRow(
          pendingTranslation("Exposure bias"),
          "$sign${_trimNumber(exposureBias)} EV",
        ),
      );
    }
    final int? metering = _intValue(exif, "EXIF MeteringMode");
    final String? meteringText = _decodeMeteringMode(context, metering);
    if (meteringText != null) {
      rows.add(_ExifRow(pendingTranslation("Metering mode"), meteringText));
    }
    final int? flash = _intValue(exif, "EXIF Flash");
    if (flash != null) {
      rows.add(
        _ExifRow(
          pendingTranslation("Flash"),
          (flash & 0x1) == 0x1
              ? pendingTranslation("Fired")
              : pendingTranslation("Did not fire"),
        ),
      );
    }
    final int? whiteBalance = _intValue(exif, "EXIF WhiteBalance");
    if (whiteBalance != null && whiteBalance > 0) {
      rows.add(
        _ExifRow(
          pendingTranslation("White balance"),
          whiteBalance == 1
              ? pendingTranslation("Manual")
              : pendingTranslation("Auto"),
        ),
      );
    }
    final int? width = _positiveDimension(exif, "EXIF ExifImageWidth");
    final int? height = _positiveDimension(exif, "EXIF ExifImageLength");
    if (width != null && height != null) {
      final double megaPixels = (width * height) / 1000000;
      rows.add(
        _ExifRow(
          pendingTranslation("Resolution"),
          "$width × $height (${megaPixels.toStringAsFixed(1)} MP)",
        ),
      );
    }

    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(pendingTranslation("Capture settings")),
        const SizedBox(height: 6),
        ...rows,
      ],
    );
  }

  String? _decodeMeteringMode(BuildContext context, int? mode) {
    if (mode == null) return null;
    switch (mode) {
      case 1:
        return pendingTranslation("Average");
      case 2:
        return pendingTranslation("Center-weighted average");
      case 3:
        return pendingTranslation("Spot");
      case 4:
        return pendingTranslation("Multi-spot");
      case 5:
        return pendingTranslation("Pattern");
      case 6:
        return pendingTranslation("Partial");
      case 255:
        return pendingTranslation("Other");
      default:
        return null;
    }
  }
}

class _CameraAndLensSection extends StatelessWidget {
  final Map<String, IfdTag> exif;
  const _CameraAndLensSection({required this.exif});

  String? _printable(String key) {
    final IfdTag? tag = exif[key];
    final String? value = tag?.printable.trim();
    if (value == null || value.isEmpty || value.toLowerCase() == "null") {
      return null;
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final rows = <_ExifRow>[];
    final String? make = _printable("Image Make");
    final String? model = _printable("Image Model");
    if (make != null && model != null && model.startsWith(make)) {
      rows.add(_ExifRow(context.strings.camera, model));
    } else {
      if (make != null) rows.add(_ExifRow(context.strings.camera, make));
      if (model != null) rows.add(_ExifRow(pendingTranslation("Model"), model));
    }
    final String? lens = _printable("EXIF LensModel");
    if (lens != null) {
      rows.add(_ExifRow(pendingTranslation("Lens"), lens));
    }
    final String? software = _printable("Image Software");
    if (software != null) {
      rows.add(_ExifRow(pendingTranslation("Software"), software));
    }
    final int? colorSpace = _intValue(exif, "EXIF ColorSpace");
    if (colorSpace != null) {
      final String? colorSpaceText = colorSpace == 1
          ? pendingTranslation("sRGB")
          : colorSpace == 0xFFFF
          ? pendingTranslation("Uncalibrated")
          : null;
      if (colorSpaceText != null) {
        rows.add(_ExifRow(pendingTranslation("Color space"), colorSpaceText));
      }
    }
    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(pendingTranslation("Camera & lens")),
        const SizedBox(height: 6),
        ...rows,
      ],
    );
  }
}

class _AllTagsSection extends StatelessWidget {
  final Map<String, IfdTag> exif;
  const _AllTagsSection({required this.exif});

  @override
  Widget build(BuildContext context) {
    final textTheme = getEnteTextTheme(context);
    final String data = exif.entries
        .map((entry) => "${entry.key}: ${entry.value}")
        .join("\n");
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        title: Text(pendingTranslation("All EXIF tags"), style: textTheme.smallBold),
        iconColor: textTheme.smallMuted.color,
        collapsedIconColor: textTheme.smallMuted.color,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(
              data.isEmpty ? context.strings.noExifData : data,
              style: TextStyle(
                fontSize: 12,
                fontFeatures: const [FontFeature.tabularFigures()],
                height: 1.4,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExifRow extends StatelessWidget {
  final String label;
  final String value;

  const _ExifRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final textTheme = getEnteTextTheme(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: textTheme.smallMuted),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: textTheme.small,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

int? _intValue(Map<String, IfdTag> exif, String key) {
  final IfdTag? tag = exif[key];
  if (tag == null) return null;
  final values = tag.values.toList();
  if (values.isEmpty) return null;
  final value = values[0];
  if (value is int) return value;
  if (value is num) return value.truncate();
  if (value is Ratio && value.denominator != 0) {
    return (value.numerator / value.denominator).truncate();
  }
  return null;
}

int? _positiveDimension(Map<String, IfdTag> exif, String key) {
  final int? value = _intValue(exif, key);
  if (value == null || value <= 0) return null;
  return value;
}

double? _ratioDoubleValue(Map<String, IfdTag> exif, String key) {
  final IfdTag? tag = exif[key];
  if (tag == null) return null;
  final values = tag.values.toList();
  for (final value in values) {
    if (value is Ratio) {
      if (value.denominator != 0) {
        return value.numerator / value.denominator;
      }
    } else if (value is num) {
      return value.toDouble();
    }
  }
  return null;
}

String _trimNumber(double value) {
  String text = value.toStringAsFixed(2);
  text = text.replaceFirst(RegExp(r"0+$"), "");
  return text.endsWith(".") ? text.substring(0, text.length - 1) : text;
}
