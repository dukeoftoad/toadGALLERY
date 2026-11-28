import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";

/// The toadGALLERY wordmark: crisp vector toad mark + wordmark text, used
/// wherever the app brand appears (home header, onboarding app bar).
class ToadGalleryWordmark extends StatelessWidget {
  const ToadGalleryWordmark({
    super.key,
    required this.color,
    this.fontSize = 14.0,
    this.markSize = 20.0,
  });

  final Color color;
  final double fontSize;
  final double markSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          "assets/icons/toad_mark.svg",
          width: markSize,
          height: markSize,
        ),
        const SizedBox(width: 6),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontFamily: "Inter",
              fontSize: fontSize,
              letterSpacing: 0.2,
              color: color,
            ),
            children: const [
              TextSpan(
                text: "toad",
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              TextSpan(
                text: "GALLERY",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
