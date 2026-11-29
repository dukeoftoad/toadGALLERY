import 'package:ente_components/theme/colors.dart' show ColorTokens;
import 'package:ente_components/theme/theme.dart' show ComponentColorTokens;
import 'package:flutter/material.dart';
import 'package:toadgallery/ente_theme_data.dart';
import 'package:toadgallery/theme/colors.dart';

/// Curated theme presets for toadGALLERY, including the signature ToadTheme.
enum ToadThemePreset {
  toadClassic(
    id: 'toad_classic',
    title: 'ToadTheme',
    subtitle: 'Signature sage & forest green',
    isSignature: true,
    lightPreview: [Color(0xFFF9FAF5), Color(0xFFE7EDDF), Color(0xFF426B44)],
    darkPreview: [Color(0xFF08140F), Color(0xFF20362B), Color(0xFFB7D69A)],
  ),
  lilyPond(
    id: 'lily_pond',
    title: 'Lily Pond',
    subtitle: 'Cool dewdrop & emerald teal',
    isSignature: false,
    lightPreview: [Color(0xFFF2F8F5), Color(0xFFDFF0E8), Color(0xFF1F6E58)],
    darkPreview: [Color(0xFF071614), Color(0xFF17332C), Color(0xFF7ED4B8)],
  ),
  warmTerrarium(
    id: 'warm_terrarium',
    title: 'Warm Terrarium',
    subtitle: 'Sunlit parchment & moss olive',
    isSignature: false,
    lightPreview: [Color(0xFFFAF6EE), Color(0xFFEDE5D5), Color(0xFF5E6B38)],
    darkPreview: [Color(0xFF14120D), Color(0xFF2B271D), Color(0xFFC4D188)],
  ),
  amoledToad(
    id: 'amoled_toad',
    title: 'AMOLED Toad',
    subtitle: 'Pure pitch-black OLED & sage',
    isSignature: false,
    lightPreview: [Color(0xFFF7F9F4), Color(0xFFE9EFE4), Color(0xFF2F4B3A)],
    darkPreview: [Color(0xFF000000), Color(0xFF111A14), Color(0xFFB7D69A)],
  );

  const ToadThemePreset({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.isSignature,
    required this.lightPreview,
    required this.darkPreview,
  });

  final String id;
  final String title;
  final String subtitle;
  final bool isSignature;
  final List<Color> lightPreview;
  final List<Color> darkPreview;

  static ToadThemePreset fromId(String? id) {
    return ToadThemePreset.values.firstWhere(
      (preset) => preset.id == id,
      orElse: () => ToadThemePreset.toadClassic,
    );
  }
}

/// ThemeExtension carrying the active [EnteColorScheme] for [ToadThemePreset].
class ToadColorSchemeExtension extends ThemeExtension<ToadColorSchemeExtension> {
  const ToadColorSchemeExtension({
    required this.light,
    required this.dark,
  });

  final EnteColorScheme light;
  final EnteColorScheme dark;

  @override
  ToadColorSchemeExtension copyWith({
    EnteColorScheme? light,
    EnteColorScheme? dark,
  }) {
    return ToadColorSchemeExtension(
      light: light ?? this.light,
      dark: dark ?? this.dark,
    );
  }

  @override
  ToadColorSchemeExtension lerp(
    covariant ThemeExtension<ToadColorSchemeExtension>? other,
    double t,
  ) {
    if (other is! ToadColorSchemeExtension) return this;
    return t < 0.5 ? this : other;
  }
}

EnteColorScheme _buildLightScheme(ToadThemePreset preset) {
  switch (preset) {
    case ToadThemePreset.toadClassic:
      return lightScheme;
    case ToadThemePreset.lilyPond:
      return const EnteColorScheme(
        Color(0xFFF2F8F5),
        Color(0xFFE8F4EE),
        Color(0xFFDFF0E8),
        Color.fromRGBO(242, 248, 245, 0.94),
        Color.fromRGBO(242, 248, 245, 0.80),
        Color.fromRGBO(242, 248, 245, 0.30),
        Color(0xFF133A2E),
        Color.fromRGBO(19, 58, 46, 0.68),
        Color.fromRGBO(19, 58, 46, 0.50),
        Color.fromRGBO(19, 58, 46, 0.70),
        Color(0xFF1F6E58),
        Color(0xFF175544),
        Color.fromRGBO(19, 58, 46, 0.24),
        Color.fromRGBO(19, 58, 46, 0.10),
        Color.fromRGBO(31, 110, 88, 0.06),
        Color.fromRGBO(31, 110, 88, 0.12),
        Color(0xFFD5E8DF),
        Color(0xFF133A2E),
        Color.fromRGBO(19, 58, 46, 0.24),
        Color.fromRGBO(19, 58, 46, 0.12),
        Color.fromRGBO(19, 58, 46, 0.06),
        Color.fromRGBO(19, 58, 46, 0.65),
        Color.fromRGBO(0, 0, 0, 0.08),
        Color.fromRGBO(0, 0, 0, 0.50),
        Color.fromRGBO(19, 58, 46, 0.88),
        menuItemIconStrokeLight,
        fillLight,
        Color(0xFFDFF0E8),
        Color(0xFFC9E3D7),
        Color(0xFFB1D4C4),
        Color(0xFF1F6E58),
        contentLight,
        contentDarkLight,
        contentDarkerLight,
        Color(0xFF4F7265),
        contentLighterLight,
        contentLightestLight,
        contentReverseLight,
        Color(0xFFCFE3D9),
        Color(0xFFB7D3C5),
        Color(0xFF1F6E58),
        Color(0xFF175544),
        Color(0xFF114134),
        Color(0xFFD5ECE2),
        Color(0xFF9AD0BA),
        red,
        redDark,
        redDarker,
        redLightLight,
        primary700: Color(0xFF133A2E),
        primary500: Color(0xFF1F6E58),
        primary400: Color(0xFF2D8A70),
        primary300: Color(0xFF7ED4B8),
      );
    case ToadThemePreset.warmTerrarium:
      return const EnteColorScheme(
        Color(0xFFFAF6EE),
        Color(0xFFF3ECE0),
        Color(0xFFEDE5D5),
        Color.fromRGBO(250, 246, 238, 0.94),
        Color.fromRGBO(250, 246, 238, 0.80),
        Color.fromRGBO(250, 246, 238, 0.30),
        Color(0xFF2D311E),
        Color.fromRGBO(45, 49, 30, 0.68),
        Color.fromRGBO(45, 49, 30, 0.50),
        Color.fromRGBO(45, 49, 30, 0.70),
        Color(0xFF5E6B38),
        Color(0xFF4A552A),
        Color.fromRGBO(45, 49, 30, 0.24),
        Color.fromRGBO(45, 49, 30, 0.10),
        Color.fromRGBO(94, 107, 56, 0.06),
        Color.fromRGBO(94, 107, 56, 0.12),
        Color(0xFFE5DCCB),
        Color(0xFF2D311E),
        Color.fromRGBO(45, 49, 30, 0.24),
        Color.fromRGBO(45, 49, 30, 0.12),
        Color.fromRGBO(45, 49, 30, 0.06),
        Color.fromRGBO(45, 49, 30, 0.65),
        Color.fromRGBO(0, 0, 0, 0.08),
        Color.fromRGBO(0, 0, 0, 0.50),
        Color.fromRGBO(45, 49, 30, 0.88),
        menuItemIconStrokeLight,
        fillLight,
        Color(0xFFEDE5D5),
        Color(0xFFE0D5C0),
        Color(0xFFCFC1A6),
        Color(0xFF5E6B38),
        contentLight,
        contentDarkLight,
        contentDarkerLight,
        Color(0xFF6B6A56),
        contentLighterLight,
        contentLightestLight,
        contentReverseLight,
        Color(0xFFE3DAC7),
        Color(0xFFD2C7B0),
        Color(0xFF5E6B38),
        Color(0xFF4A552A),
        Color(0xFF39421F),
        Color(0xFFE6EBD1),
        Color(0xFFC0CA95),
        red,
        redDark,
        redDarker,
        redLightLight,
        primary700: Color(0xFF39421F),
        primary500: Color(0xFF5E6B38),
        primary400: Color(0xFF748448),
        primary300: Color(0xFFC4D188),
      );
    case ToadThemePreset.amoledToad:
      return lightScheme;
  }
}

EnteColorScheme _buildDarkScheme(ToadThemePreset preset) {
  switch (preset) {
    case ToadThemePreset.toadClassic:
      return darkScheme;
    case ToadThemePreset.lilyPond:
      return const EnteColorScheme(
        Color(0xFF071614),
        Color(0xFF0F2420),
        Color(0xFF17332C),
        backdropBaseDark,
        backdropMutedDark,
        backdropFaintDark,
        Color(0xFFE6F4EF),
        Color.fromRGBO(230, 244, 239, 0.72),
        Color.fromRGBO(230, 244, 239, 0.55),
        Color.fromRGBO(230, 244, 239, 0.95),
        fillBaseDark,
        fillBasePressedDark,
        fillStrongDark,
        fillMutedDark,
        fillFaintDark,
        fillFaintPressedDark,
        Color(0xFF1F3D35),
        strokeBaseDark,
        strokeMutedDark,
        strokeFaintDark,
        strokeFainterDark,
        blurStrokeBaseDark,
        blurStrokeFaintDark,
        blurStrokePressedDark,
        tabIconDark,
        menuItemIconStrokeDark,
        fillDark,
        Color(0xFF0F2420),
        Color(0xFF17332C),
        Color(0xFF23473E),
        fillReverseDark,
        contentDark,
        contentDarkDark,
        contentDarkerDark,
        contentLightDark,
        contentLighterDark,
        contentLightestDark,
        contentReverseDark,
        Color(0xFF17302A),
        Color(0xFF2B4D44),
        Color(0xFF2B8A70),
        Color(0xFF1F6E58),
        Color(0xFF154E3E),
        Color(0xFF17332C),
        Color(0xFF3C6E60),
        red,
        redDark,
        redDarker,
        redLightDark,
        primary700: Color(0xFF1F6E58),
        primary500: Color(0xFF2B8A70),
        primary400: Color(0xFF4CA88E),
        primary300: Color(0xFF7ED4B8),
      );
    case ToadThemePreset.warmTerrarium:
      return const EnteColorScheme(
        Color(0xFF14120D),
        Color(0xFF1E1B14),
        Color(0xFF2B271D),
        backdropBaseDark,
        backdropMutedDark,
        backdropFaintDark,
        Color(0xFFF5EFE2),
        Color.fromRGBO(245, 239, 226, 0.72),
        Color.fromRGBO(245, 239, 226, 0.55),
        Color.fromRGBO(245, 239, 226, 0.95),
        fillBaseDark,
        fillBasePressedDark,
        fillStrongDark,
        fillMutedDark,
        fillFaintDark,
        fillFaintPressedDark,
        Color(0xFF383326),
        strokeBaseDark,
        strokeMutedDark,
        strokeFaintDark,
        strokeFainterDark,
        blurStrokeBaseDark,
        blurStrokeFaintDark,
        blurStrokePressedDark,
        tabIconDark,
        menuItemIconStrokeDark,
        fillDark,
        Color(0xFF1E1B14),
        Color(0xFF2B271D),
        Color(0xFF3C372A),
        fillReverseDark,
        contentDark,
        contentDarkDark,
        contentDarkerDark,
        contentLightDark,
        contentLighterDark,
        contentLightestDark,
        contentReverseDark,
        Color(0xFF27231A),
        Color(0xFF453F30),
        Color(0xFF748448),
        Color(0xFF5E6B38),
        Color(0xFF424B26),
        Color(0xFF2B271D),
        Color(0xFF636B42),
        red,
        redDark,
        redDarker,
        redLightDark,
        primary700: Color(0xFF5E6B38),
        primary500: Color(0xFF748448),
        primary400: Color(0xFF93A55F),
        primary300: Color(0xFFC4D188),
      );
    case ToadThemePreset.amoledToad:
      return const EnteColorScheme(
        Color(0xFF000000),
        Color(0xFF0C120E),
        Color(0xFF16221A),
        Color.fromRGBO(0, 0, 0, 0.94),
        backdropMutedDark,
        backdropFaintDark,
        textBaseDark,
        textMutedDark,
        textFaintDark,
        blurTextBaseDark,
        fillBaseDark,
        fillBasePressedDark,
        fillStrongDark,
        fillMutedDark,
        fillFaintDark,
        fillFaintPressedDark,
        Color(0xFF1D2B22),
        strokeBaseDark,
        strokeMutedDark,
        strokeFaintDark,
        strokeFainterDark,
        blurStrokeBaseDark,
        blurStrokeFaintDark,
        blurStrokePressedDark,
        tabIconDark,
        menuItemIconStrokeDark,
        fillDark,
        Color(0xFF0C120E),
        Color(0xFF16221A),
        Color(0xFF24362B),
        fillReverseDark,
        contentDark,
        contentDarkDark,
        contentDarkerDark,
        contentLightDark,
        contentLighterDark,
        contentLightestDark,
        contentReverseDark,
        Color(0xFF141E17),
        Color(0xFF2E4234),
        green,
        greenDark,
        greenDarker,
        Color(0xFF16221A),
        greenStrokeDark,
        red,
        redDark,
        redDarker,
        redLightDark,
        primary700: Color(0xFF24382A),
        primary500: Color(0xFF426B44),
        primary400: Color(0xFF547C63),
        primary300: Color(0xFFB7D69A),
      );
  }
}

ComponentColorTokens _componentTokensFor(
  ToadThemePreset preset,
  Brightness brightness,
) {
  final base = brightness == Brightness.light ? ColorTokens.light : ColorTokens.dark;
  final scheme = brightness == Brightness.light
      ? _buildLightScheme(preset)
      : _buildDarkScheme(preset);
  final primaryColor = brightness == Brightness.light
      ? scheme.greenBase
      : scheme.primary300;
  return ComponentColorTokens(
    ColorTokens(
      primaryLight: scheme.greenLight,
      primaryLightHover: base.primaryLightHover,
      primaryLightPressed: base.primaryLightPressed,
      primaryStroke: scheme.greenStroke,
      primary: primaryColor,
      primaryDark: scheme.greenDark,
      primaryDarker: scheme.greenDarker,
      greenLight: scheme.greenLight,
      greenLightHover: base.greenLightHover,
      greenLightPressed: base.greenLightPressed,
      greenStroke: scheme.greenStroke,
      green: primaryColor,
      greenDark: scheme.greenDark,
      greenDarker: scheme.greenDarker,
      blueLight: base.blueLight,
      blueLightHover: base.blueLightHover,
      blueLightPressed: base.blueLightPressed,
      blueStroke: base.blueStroke,
      blue: base.blue,
      blueDark: base.blueDark,
      blueDarker: base.blueDarker,
      purpleLight: base.purpleLight,
      purpleLightHover: base.purpleLightHover,
      purpleLightPressed: base.purpleLightPressed,
      purpleStroke: base.purpleStroke,
      purple: base.purple,
      purpleDark: base.purpleDark,
      purpleDarker: base.purpleDarker,
      warningLight: base.warningLight,
      warning: base.warning,
      warningDark: base.warningDark,
      warningDarker: base.warningDarker,
      cautionLight: base.cautionLight,
      caution: base.caution,
      textLight: scheme.textMuted,
      textBase: scheme.textBase,
      textDark: base.textDark,
      textDarker: base.textDarker,
      textLighter: base.textLighter,
      textLightest: base.textLightest,
      textReverse: base.textReverse,
      iconColor: scheme.textBase,
      backgroundBase: scheme.backgroundColour,
      fillLight: scheme.backgroundElevated,
      fillBase: scheme.fillBase,
      fillDark: scheme.backgroundElevated2,
      fillDarker: base.fillDarker,
      fillDarkest: base.fillDarkest,
      strokeDark: scheme.strokeMuted,
      strokeFaint: scheme.strokeFaint,
      accentOrangeLight: base.accentOrangeLight,
      accentPinkLight: base.accentPinkLight,
      accentTealLight: base.accentTealLight,
      accentOrange: base.accentOrange,
      accentPink: base.accentPink,
      accentTeal: base.accentTeal,
      specialContentReverse: base.specialContentReverse,
      specialScrim: base.specialScrim,
      specialWhite: base.specialWhite,
      specialWhiteOverlay: base.specialWhiteOverlay,
    ),
  );
}

ThemeData buildToadLightTheme(ToadThemePreset preset) {
  final scheme = _buildLightScheme(preset);
  final compTokens = _componentTokensFor(preset, Brightness.light);
  return lightThemeData.copyWith(
    primaryColor: scheme.greenBase,
    scaffoldBackgroundColor: scheme.backgroundColour,
    cardColor: scheme.backgroundElevated,
    colorScheme: lightThemeData.colorScheme.copyWith(
      surface: scheme.backgroundColour,
    ),
    appBarTheme: lightThemeData.appBarTheme.copyWith(
      backgroundColor: scheme.backgroundColour,
    ),
    extensions: [
      compTokens,
      ToadColorSchemeExtension(
        light: scheme,
        dark: _buildDarkScheme(preset),
      ),
    ],
  );
}

ThemeData buildToadDarkTheme(ToadThemePreset preset) {
  final scheme = _buildDarkScheme(preset);
  final compTokens = _componentTokensFor(preset, Brightness.dark);
  return darkThemeData.copyWith(
    primaryColor: scheme.primary300,
    scaffoldBackgroundColor: scheme.backgroundColour,
    cardColor: scheme.backgroundElevated,
    colorScheme: darkThemeData.colorScheme.copyWith(
      surface: scheme.backgroundColour,
    ),
    appBarTheme: darkThemeData.appBarTheme.copyWith(
      backgroundColor: scheme.backgroundColour,
    ),
    extensions: [
      compTokens,
      ToadColorSchemeExtension(
        light: _buildLightScheme(preset),
        dark: scheme,
      ),
    ],
  );
}
