import "package:ente_strings/ente_strings.dart";
import "package:flutter/material.dart";
import 'package:toadgallery/models/file/file.dart';
import "package:toadgallery/utils/image_util.dart";
import "package:toadgallery/utils/pending_translation.dart";

/// A compact RAW | JPG toggle shown in the photo viewer when the currently
/// open file belongs to a RAW+JPEG capture pair. Tapping it swaps between the
/// two sides of the pair.
class RawJpegPairSwitchChip extends StatelessWidget {
  final EnteFile currentFile;
  final VoidCallback onSwitchToTwin;

  const RawJpegPairSwitchChip({
    super.key,
    required this.currentFile,
    required this.onSwitchToTwin,
  });

  bool get _currentIsRaw => isRawImageFileName(currentFile.displayName);

  @override
  Widget build(BuildContext context) {
    final String targetLabel = _currentIsRaw
        ? pendingTranslation("View JPEG")
        : pendingTranslation("View RAW");
    return Tooltip(
      message: targetLabel,
      child: GestureDetector(
        onTap: onSwitchToTwin,
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Segment(label: pendingTranslation("RAW"), active: _currentIsRaw),
              Icon(
                Icons.swap_horiz,
                size: 14,
                color: Colors.white.withValues(alpha: 0.6),
              ),
              _Segment(label: pendingTranslation("JPEG"), active: !_currentIsRaw),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool active;

  const _Segment({required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: active ? Colors.black : Colors.white.withValues(alpha: 0.72),
        ),
      ),
    );
  }
}
