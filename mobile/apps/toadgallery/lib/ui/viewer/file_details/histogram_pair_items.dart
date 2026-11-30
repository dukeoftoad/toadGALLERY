import 'dart:typed_data';

import "package:ente_components/ente_components.dart";
import "package:ente_components/hugeicons.dart";
import "package:ente_strings/ente_strings.dart";
import 'package:flutter/material.dart';
import 'package:toadgallery/models/file/file.dart';
import 'package:toadgallery/theme/ente_theme.dart';
import "package:toadgallery/ui/components/image_histogram_widget.dart";
import 'package:toadgallery/ui/components/info_item_widget.dart';
import 'package:toadgallery/ui/viewer/file/detail_page.dart';
import "package:toadgallery/utils/image_util.dart";
import "package:toadgallery/utils/pending_translation.dart";

/// Menu-style card showing an RGB histogram of the photo, computed from the
/// origin image (or the embedded RAW preview for camera RAW files).
class HistogramItemWidget extends StatelessWidget {
  final Uint8List? bytes;
  final String cacheKey;

  const HistogramItemWidget({
    super.key,
    required this.bytes,
    required this.cacheKey,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.componentColors;
    final textTheme = getEnteTextTheme(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: colors.fillLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              HugeIcon(
                icon: HugeIcons.strokeRoundedDashboardSquare02,
                size: IconSizes.small,
                color: colors.textLight,
              ),
              const SizedBox(width: 12),
              Text(pendingTranslation("Histogram"), style: textTheme.small),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              color: Colors.black.withValues(alpha: 0.35),
              padding: const EdgeInsets.all(4),
              child: ImageHistogramFromBytes(
                bytes: bytes,
                cacheKey: cacheKey,
                height: 76,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Menu item surfacing the paired RAW/JPEG twin of the current file.
/// Tapping it closes the details sheet and opens a viewer for the pair.
class PairedFileInfoItemWidget extends StatelessWidget {
  final EnteFile file;
  final EnteFile twin;

  const PairedFileInfoItemWidget({
    super.key,
    required this.file,
    required this.twin,
  });

  @override
  Widget build(BuildContext context) {
    final bool twinIsRaw = isRawImageFileName(twin.displayName);
    return InfoItemWidget(
      leadingIconWidget: HugeIcon(
        icon: HugeIcons.strokeRoundedCopy01,
        size: IconSizes.small,
        color: context.componentColors.textLight,
      ),
      title: pendingTranslation("RAW + JPEG pair"),
      subtitleSection: [
        Text(
          twinIsRaw
              ? pendingTranslation("RAW side: ${twin.displayName}")
              : pendingTranslation("JPEG side: ${twin.displayName}"),
          style: getEnteTextTheme(context).miniBoldMuted,
        ),
      ],
      onTap: () => _viewTwin(context),
      useMenuStyle: true,
    );
  }

  void _viewTwin(BuildContext context) {
    final NavigatorState navigator = Navigator.of(context);
    navigator.pop(); // close the details sheet first
    navigator.pushReplacement(
      _fadePageRoute(
        DetailPage(
          DetailPageConfiguration([file, twin], 1, "pair_twin"),
        ),
      ),
    );
  }
}

PageRouteBuilder<void> _fadePageRoute(Widget page) {
  return PageRouteBuilder(
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      );
    },
    transitionDuration: const Duration(milliseconds: 200),
  );
}
