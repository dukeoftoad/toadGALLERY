import "package:flutter/material.dart";

/// The toadGALLERY wordmark: toad mark + wordmark text, used wherever the
/// upstream branding used to appear (home header, onboarding app bar).
class ToadGalleryWordmark extends StatelessWidget {
  const ToadGalleryWordmark({
    super.key,
    required this.color,
    this.fontSize = 13.5,
  });

  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          "assets/toad_icon.png",
          width: 17,
          height: 17,
        ),
        const SizedBox(width: 5),
        Text(
          "toadGALLERY",
          style: TextStyle(
            fontFamily: "Inter",
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
            color: color,
          ),
        ),
      ],
    );
  }
}
