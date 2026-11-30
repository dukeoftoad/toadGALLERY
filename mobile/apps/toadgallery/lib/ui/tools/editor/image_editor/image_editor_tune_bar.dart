import 'dart:math';
import 'dart:typed_data';

import "package:ente_components/ente_components.dart";
import "package:ente_components/hugeicons.dart";
import "package:ente_strings/ente_strings.dart";
import 'package:flutter/material.dart';
import "package:flutter/services.dart";
import "package:flutter_svg/svg.dart";
import 'package:pro_image_editor/core/mixins/converted_configs.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import "package:toadgallery/ui/components/image_histogram_widget.dart";
import "package:toadgallery/ui/tools/editor/image_editor/image_editor_adjust_slider.dart";
import "package:toadgallery/ui/tools/editor/image_editor/image_editor_configs_mixin.dart";
import "package:toadgallery/ui/tools/editor/image_editor/image_editor_constants.dart";
import "package:toadgallery/ui/tools/editor/image_editor/image_editor_histogram_overlay.dart";

class ImageEditorTuneBar extends StatefulWidget with SimpleConfigsAccess {
  const ImageEditorTuneBar({
    super.key,
    required this.configs,
    required this.callbacks,
    required this.editor,
  });

  final TuneEditorState editor;

  @override
  final ProImageEditorConfigs configs;

  @override
  final ProImageEditorCallbacks callbacks;

  @override
  State<ImageEditorTuneBar> createState() => _ImageEditorTuneBarState();
}

class _ImageEditorTuneBarState extends State<ImageEditorTuneBar>
    with ImageEditorConvertedConfigs, SimpleConfigsAccessState {
  TuneEditorState get tuneEditor => widget.editor;

  final Map<int, double> _lastValues = {};
  bool _autoEnhancing = false;

  void _handleTuneItemTap(int index) {
    if (tuneEditor.selectedIndex == index) {
      final currentValue = tuneEditor.tuneAdjustmentMatrix[index].value;
      if (currentValue != 0) {
        _lastValues[index] = currentValue;
        tuneEditor.onChanged(0);
      } else if (_lastValues.containsKey(index)) {
        tuneEditor.onChanged(_lastValues[index]!);
      }
      _refreshHistogram();
    } else {
      tuneEditor.setState(() {
        tuneEditor.selectedIndex = index;
      });
    }
  }

  void _refreshHistogram() {
    EditorHistogramScope.maybeOf(context)?.requestRefresh();
  }

  /// One-tap auto-enhance: captures the editor's current output, analyses its
  /// histogram and routes exposure/brightness/contrast/saturation corrections
  /// through the same code path a slider drag uses (one undo snapshot, live
  /// matrix updates, history screenshot).
  Future<void> _applyAutoEnhance() async {
    if (_autoEnhancing) return;
    _autoEnhancing = true;
    try {
      final Uint8List? bytes = await EditorHistogramScope.maybeOf(
        context,
      )?.captureCurrentImage?.call();
      if (bytes == null || bytes.isEmpty || !mounted) return;
      final ImageHistogramData? data = await computeImageHistogramFromBytes(
        bytes,
        useCache: false,
      );
      if (data == null || !mounted) return;
      final corrections = _autoEnhanceCorrections(data);
      if (corrections.isNotEmpty) {
        _applyCorrections(corrections);
      }
    } finally {
      _autoEnhancing = false;
    }
  }

  /// Resets every tune adjustment to neutral while keeping undo available.
  void _resetAll() {
    final bool anyValue = tuneEditor.tuneAdjustmentMatrix.any(
      (item) => item.value != 0,
    );
    if (!anyValue) return;
    _applyCorrections({
      for (final item in tuneEditor.tuneAdjustmentList) item.id: 0,
    });
  }

  void _applyCorrections(Map<String, double> corrections) {
    tuneEditor.onChangedStart(0);
    final int originalSelected = tuneEditor.selectedIndex;
    for (final entry in corrections.entries) {
      final int index = tuneEditor.tuneAdjustmentList.indexWhere(
        (item) => item.id == entry.key,
      );
      if (index == -1) continue;
      tuneEditor.setState(() {
        tuneEditor.selectedIndex = index;
      });
      tuneEditor.onChanged(entry.value);
    }
    tuneEditor.setState(() {
      tuneEditor.selectedIndex = originalSelected;
    });
    tuneEditor.onChangedEnd(0);
    _refreshHistogram();
  }

  /// Derives gentle, bounded corrections from the luminance histogram:
  /// lifts underexposed midtones, stretches a compressed tonal range and
  /// adds saturation to washed-out images.
  Map<String, double> _autoEnhanceCorrections(ImageHistogramData data) {
    if (data.sampleCount == 0) return {};

    double percentile(double fraction) {
      final int target = (data.sampleCount * fraction).round();
      int acc = 0;
      for (int i = 0; i < data.luma.length; i++) {
        acc += data.luma[i];
        if (acc >= target) return i / (data.luma.length - 1);
      }
      return 1.0;
    }

    double channelMean(Int32List bins) {
      int sum = 0;
      for (int i = 0; i < bins.length; i++) {
        sum += bins[i] * i;
      }
      return sum / data.sampleCount / 255;
    }

    final double p2 = percentile(0.02);
    final double p50 = percentile(0.50);
    final double p98 = percentile(0.98);
    final double spread = p98 - p2;
    final double rMean = channelMean(data.red);
    final double gMean = channelMean(data.green);
    final double bMean = channelMean(data.blue);
    final double channelSpread =
        max(max(rMean, gMean), bMean) - min(min(rMean, gMean), bMean);

    final corrections = <String, double>{};

    if (p50 < 0.42 && p98 < 0.985) {
      corrections['exposure'] = ((0.45 - p50) * 0.8).clamp(0.05, 0.45);
    }
    if (p50 < 0.4) {
      corrections['brightness'] = ((0.5 - p50) * 0.3).clamp(0.04, 0.3);
    }
    if (spread < 0.82) {
      corrections['contrast'] = ((0.86 - spread) * 0.5).clamp(0.05, 0.4);
    }
    if (channelSpread < 0.035 && spread > 0.3) {
      corrections['saturation'] = 0.12;
    }
    return corrections;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [_buildFunctions(constraints)],
        );
      },
    );
  }

  Widget _buildFunctions(BoxConstraints constraints) {
    return SizedBox(
      width: double.infinity,
      height: editorBottomBarHeight,
      child: FadeInUp(
        duration: fadeInDuration,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            SizedBox(
              height: 90,
              child: SingleChildScrollView(
                controller: tuneEditor.bottomBarScrollCtrl,
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildTuneActionButton(
                      hugeIcon: HugeIcons.strokeRoundedMagicWand01,
                      label: pendingTranslation("Auto"),
                      isLoading: _autoEnhancing,
                      onTap: _applyAutoEnhance,
                    ),
                    _buildTuneActionButton(
                      hugeIcon: HugeIcons.strokeRoundedRefresh,
                      label: pendingTranslation("Reset"),
                      onTap: _resetAll,
                    ),
                    ...List.generate(
                      tuneEditor.tuneAdjustmentMatrix.length,
                      (index) {
                        final item = tuneEditor.tuneAdjustmentList[index];
                        return TuneItem(
                          id: item.id,
                          icon: item.icon,
                          label: item.label,
                          isSelected: tuneEditor.selectedIndex == index,
                          value: tuneEditor.tuneAdjustmentMatrix[index].value,
                          max: item.max,
                          min: item.min,
                          onTap: () => _handleTuneItemTap(index),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            RepaintBoundary(
              child: StreamBuilder(
                stream: tuneEditor.uiStream.stream,
                builder: (context, snapshot) {
                  final activeOption =
                      tuneEditor.tuneAdjustmentList[tuneEditor.selectedIndex];
                  final activeMatrix =
                      tuneEditor.tuneAdjustmentMatrix[tuneEditor.selectedIndex];

                  return ImageEditorAdjustSlider(
                    min: activeOption.min,
                    max: activeOption.max,
                    value: activeMatrix.value,
                    onChanged: (value) {
                      tuneEditor.onChanged(value);
                      _refreshHistogram();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
  /// Circular action button (Auto / Reset) styled like the tune items so the
  /// row reads as one control group.
  Widget _buildTuneActionButton({
    required List<List<dynamic>> hugeIcon,
    required String label,
    required VoidCallback onTap,
    bool isLoading = false,
  }) {
    final colors = context.componentColors;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 90,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.fillLight,
                border: Border.all(color: colors.fillLight, width: 2),
              ),
              child: isLoading
                  ? Padding(
                      padding: const EdgeInsets.all(18),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.primary,
                      ),
                    )
                  : HugeIcon(
                      icon: hugeIcon,
                      color: colors.iconColor,
                      size: 22,
                    ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyles.body.copyWith(color: colors.textBase),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class TuneItem extends StatelessWidget {
  final String id;
  final IconData icon;
  final String label;
  final bool isSelected;
  final double value;
  final double min;
  final double max;
  final VoidCallback onTap;

  const TuneItem({
    super.key,
    required this.id,
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.value,
    required this.min,
    required this.max,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.componentColors;
    final hugeIcon = _hugeIconForID(id);
    final svgPath = _svgPathForID(id);
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 90,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressWithValue(
              value: value,
              min: min,
              max: max,
              size: 60,
              icon: icon,
              hugeIcon: hugeIcon,
              svgPath: svgPath,
              isSelected: isSelected,
              progressColor: colors.primary,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyles.body.copyWith(color: colors.textBase),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  List<List<dynamic>>? _hugeIconForID(String id) {
    return switch (id) {
      "brightness" => HugeIcons.strokeRoundedSun01,
      "contrast" => HugeIcons.strokeRoundedSlidersHorizontal,
      "exposure" => HugeIcons.strokeRoundedCameraLens,
      "saturation" => HugeIcons.strokeRoundedDroplet,
      "temperature" => HugeIcons.strokeRoundedTemperature,
      "hue" => HugeIcons.strokeRoundedColors,
      _ => null,
    };
  }

  String? _svgPathForID(String id) {
    return switch (id) {
      "fade" => "assets/image-editor/image-editor-fade.svg",
      _ => null,
    };
  }
}

class CircularProgressWithValue extends StatefulWidget {
  final double value;
  final double min;
  final double max;
  final IconData icon;
  final List<List<dynamic>>? hugeIcon;
  final bool isSelected;
  final double size;
  final Color progressColor;
  final String? svgPath;
  final int Function(double)? displayValueBuilder;
  final String valueSuffix;

  const CircularProgressWithValue({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.icon,
    this.hugeIcon,
    this.svgPath,
    this.displayValueBuilder,
    this.valueSuffix = "",
    required this.progressColor,
    this.isSelected = false,
    this.size = 60,
  });

  @override
  State<CircularProgressWithValue> createState() =>
      _CircularProgressWithValueState();
}

class _CircularProgressWithValueState extends State<CircularProgressWithValue>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _progressAnimation;
  double _previousValue = 0.0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      animationBehavior: AnimationBehavior.preserve,
    );

    _progressAnimation = Tween<double>(begin: 0.0, end: widget.value).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _animationController.forward();
  }

  @override
  void didUpdateWidget(CircularProgressWithValue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.value < 0 && widget.value >= 0) ||
        (oldWidget.value > 0 && widget.value <= 0)) {
      HapticFeedback.selectionClick();
    }
    if (oldWidget.value != widget.value) {
      _previousValue = oldWidget.value;
      _progressAnimation =
          Tween<double>(begin: _previousValue, end: widget.value).animate(
            CurvedAnimation(
              parent: _animationController,
              curve: Curves.easeInOut,
            ),
          );
      _animationController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  int _normalizeValueForDisplay(double value, double min, double max) {
    if (min == -0.5 && max == 0.5) {
      return (value * 200).round();
    } else if (min == 0 && max == 1) {
      return (value * 100).round();
    } else if (min == -0.25 && max == 0.25) {
      return (value * 400).round();
    } else {
      return (value * 100).round();
    }
  }

  double _normalizeValueForProgress(double value, double min, double max) {
    if (min == -0.5 && max == 0.5) {
      return (value.abs() / 0.5).clamp(0.0, 1.0);
    } else if (min == 0 && max == 1) {
      return (value / 1.0).clamp(0.0, 1.0);
    } else if (min == -0.25 && max == 0.25) {
      return (value.abs() / 0.25).clamp(0.0, 1.0);
    } else {
      return (value.abs() / max.abs()).clamp(0.0, 1.0);
    }
  }

  bool _isClockwise(double value, double min, double max) {
    if (min >= 0) {
      return true;
    } else {
      return value >= 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.componentColors;
    final displayValue =
        widget.displayValueBuilder?.call(widget.value) ??
        _normalizeValueForDisplay(widget.value, widget.min, widget.max);
    final displayText = displayValue.toString();
    final prefix = displayValue > 0 ? "+" : "";
    final progressColor = widget.progressColor;

    final showValue = displayValue != 0 || widget.isSelected;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: showValue || widget.isSelected
                  ? progressColor.withValues(alpha: 0.2)
                  : colors.fillLight,
              border: Border.all(
                color: widget.isSelected
                    ? progressColor.withValues(alpha: 0.4)
                    : colors.fillLight,
                width: 2,
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _progressAnimation,
            builder: (context, child) {
              final animatedValue = displayValue == 0
                  ? 0.0
                  : _progressAnimation.value;

              final isClockwise = _isClockwise(
                animatedValue,
                widget.min,
                widget.max,
              );
              final progressValue = _normalizeValueForProgress(
                animatedValue,
                widget.min,
                widget.max,
              );

              return SizedBox(
                width: widget.size,
                height: widget.size,
                child: CustomPaint(
                  painter: CircularProgressPainter(
                    progress: progressValue,
                    isClockwise: isClockwise,
                    color: progressColor,
                  ),
                ),
              );
            },
          ),
          Align(
            alignment: Alignment.center,
            child: showValue
                ? Text(
                    "$prefix$displayText${widget.valueSuffix}",
                    style: TextStyles.bodyBold.copyWith(color: colors.textBase),
                  )
                : widget.svgPath != null
                ? SvgPicture.asset(
                    widget.svgPath!,
                    width: 22,
                    height: 22,
                    fit: BoxFit.scaleDown,
                    colorFilter: ColorFilter.mode(
                      colors.iconColor,
                      BlendMode.srcIn,
                    ),
                  )
                : widget.hugeIcon != null
                ? HugeIcon(
                    icon: widget.hugeIcon!,
                    color: colors.iconColor,
                    size: 22,
                  )
                : Icon(widget.icon, color: colors.iconColor, size: 20),
          ),
        ],
      ),
    );
  }
}

class CircularProgressPainter extends CustomPainter {
  final double progress;
  final bool isClockwise;
  final Color color;

  CircularProgressPainter({
    required this.progress,
    required this.isClockwise,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 2.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final backgroundPaint = Paint()
      ..color = Colors.transparent
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final foregroundPaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, backgroundPaint);

    if (progress > 0) {
      const startAngle = -pi / 2;
      final sweepAngle = 2 * pi * progress * (isClockwise ? 1 : -1);

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        foregroundPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
