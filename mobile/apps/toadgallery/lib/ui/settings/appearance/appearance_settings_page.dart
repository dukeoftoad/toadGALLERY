import "dart:io";

import "package:adaptive_theme/adaptive_theme.dart";
import "package:ente_components/ente_components.dart";
import "package:ente_components/hugeicons.dart";
import "package:ente_pure_utils/ente_pure_utils.dart";
import "package:ente_strings/ente_strings.dart";
import "package:ente_ui/pages/language_selector_page.dart";
import "package:figma_squircle/figma_squircle.dart";
import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:launcher_icon_switcher/launcher_icon_switcher.dart";
import "package:logging/logging.dart";
import "package:toadgallery/app.dart";
import "package:toadgallery/locale.dart";
import "package:toadgallery/service_locator.dart";
import "package:toadgallery/theme/ente_theme.dart";
import "package:toadgallery/theme/toad_themes.dart";
import "package:toadgallery/ui/settings/app_icon_selection_screen.dart";
import "package:toadgallery/ui/settings/gallery_settings_screen.dart";

class AppearanceSettingsPage extends StatefulWidget {
  const AppearanceSettingsPage({super.key});

  @override
  State<AppearanceSettingsPage> createState() => _AppearanceSettingsPageState();
}

class _AppearanceSettingsPageState extends State<AppearanceSettingsPage> {
  static final _logger = Logger("AppearanceSettingsPage");
  final _iconSwitcher = LauncherIconSwitcher();

  AdaptiveThemeMode _currentThemeMode = AdaptiveThemeMode.system;
  late ToadThemePreset _currentPreset;
  String? _currentIcon;

  @override
  void initState() {
    super.initState();
    _currentPreset = localSettings.themePreset;
    AdaptiveTheme.getThemeMode().then((value) {
      if (!mounted) return;
      setState(() {
        _currentThemeMode = value ?? AdaptiveThemeMode.system;
      });
    });
    _iconSwitcher.initialize(
      AppIcon.values.map((e) => e.id).toList(),
      AppIcon.iconGreen.id,
    );
    _iconSwitcher
        .getCurrentIcon()
        .then((icon) {
          if (!mounted) return;
          setState(() {
            _currentIcon = icon;
          });
        })
        .onError((error, stackTrace) {
          _logger.warning("Could not read current app icon", error, stackTrace);
          if (mounted) {
            setState(() {
              _currentIcon = AppIcon.iconGreen.id;
            });
          }
        });
  }

  Future<void> _selectThemeMode(AdaptiveThemeMode mode) async {
    AdaptiveTheme.of(context).setThemeMode(mode);
    setState(() {
      _currentThemeMode = mode;
    });
  }

  Future<void> _selectPreset(ToadThemePreset preset) async {
    await localSettings.setThemePreset(preset);
    if (!mounted) return;
    AdaptiveTheme.of(context).setTheme(
      light: buildToadLightTheme(preset),
      dark: buildToadDarkTheme(preset),
      notify: true,
    );
    setState(() {
      _currentPreset = preset;
    });
  }

  Future<void> _selectAppIcon(AppIcon icon) async {
    if (icon.id == _currentIcon) return;
    try {
      await _iconSwitcher.setIcon(icon.id);
      if (!mounted) return;
      setState(() {
        _currentIcon = icon.id;
      });
    } catch (error, stackTrace) {
      _logger.severe("Error changing app icon", error, stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.strings;
    final colorScheme = getEnteColorScheme(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SettingsPageScaffold(
      title: l10n.appearance,
      children: [
        if (Platform.isAndroid || kDebugMode) ...[
          _SectionLabel(title: l10n.theme),
          _ThemeModeSegmentedCard(
            currentMode: _currentThemeMode,
            onChanged: _selectThemeMode,
          ),
          const SizedBox(height: Spacing.lg),
          const _SectionLabel(title: "Theme Palette"),
          Column(
            children: [
              for (final preset in ToadThemePreset.values) ...[
                _ThemePresetCard(
                  preset: preset,
                  isDark: isDark,
                  isSelected: preset == _currentPreset,
                  onTap: () => _selectPreset(preset),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
          const SizedBox(height: Spacing.md),
        ],
        _SectionLabel(title: l10n.appIcon),
        _IntegratedAppIconCard(
          currentIconId: _currentIcon ?? AppIcon.iconGreen.id,
          onSelect: _selectAppIcon,
        ),
        const SizedBox(height: Spacing.lg),
        _SectionLabel(title: l10n.gallery),
        MenuGroupComponent(
          items: [
            SettingsItem(
              title: l10n.gallery,
              subtitle: "Grid layout, density & thumbnails",
              icon: HugeIcons.strokeRoundedImage01,
              onTap: () async {
                await routeToPage(
                  context,
                  const GallerySettingsScreen(
                    fromGalleryLayoutSettingsCTA: false,
                  ),
                );
              },
            ),
            if (appSupportedLocales.length > 1)
              SettingsItem(
                title: l10n.language,
                icon: HugeIcons.strokeRoundedTranslation,
                onTap: () async => _onLanguageTap(context),
              ),
          ],
        ),
        const SizedBox(height: Spacing.xxl),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.xs),
          child: Text(
            "Themes and app icons apply immediately across all gallery tabs.",
            style: TextStyles.mini.copyWith(color: colorScheme.textMuted),
          ),
        ),
      ],
    );
  }

  Future<void> _onLanguageTap(BuildContext context) async {
    final locale = (await getLocale())!;
    if (!context.mounted) return;
    await routeToPage(
      context,
      LanguageSelectorPage(appSupportedLocales, (locale) async {
        await setLocale(locale);
        if (!context.mounted) return;
        ToadGalleryApp.setLocale(context, locale);
      }, locale),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colorScheme = getEnteColorScheme(context);
    return Padding(
      padding: const EdgeInsets.only(left: Spacing.xs, bottom: Spacing.sm),
      child: Text(
        title,
        style: TextStyles.mini.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: colorScheme.textMuted,
        ),
      ),
    );
  }
}

class _ThemeModeSegmentedCard extends StatelessWidget {
  const _ThemeModeSegmentedCard({
    required this.currentMode,
    required this.onChanged,
  });

  final AdaptiveThemeMode currentMode;
  final ValueChanged<AdaptiveThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = getEnteColorScheme(context);
    final options = [
      (
        mode: AdaptiveThemeMode.system,
        label: "System",
        icon: HugeIcons.strokeRoundedSmartPhone01,
      ),
      (
        mode: AdaptiveThemeMode.light,
        label: "Light",
        icon: HugeIcons.strokeRoundedSun03,
      ),
      (
        mode: AdaptiveThemeMode.dark,
        label: "Dark",
        icon: HugeIcons.strokeRoundedMoon02,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: colorScheme.backgroundElevated,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: colorScheme.strokeFaint, width: 1),
      ),
      child: Row(
        children: [
          for (final opt in options)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(opt.mode),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: currentMode == opt.mode
                        ? colorScheme.greenLight
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(Radii.sm),
                    border: currentMode == opt.mode
                        ? Border.all(color: colorScheme.greenStroke, width: 1)
                        : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HugeIcon(
                        icon: opt.icon,
                        size: 20,
                        color: currentMode == opt.mode
                            ? colorScheme.greenBase
                            : colorScheme.textMuted,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        opt.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles.mini.copyWith(
                          fontWeight: currentMode == opt.mode
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: currentMode == opt.mode
                              ? colorScheme.textBase
                              : colorScheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ThemePresetCard extends StatelessWidget {
  const _ThemePresetCard({
    required this.preset,
    required this.isDark,
    required this.isSelected,
    required this.onTap,
  });

  final ToadThemePreset preset;
  final bool isDark;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = getEnteColorScheme(context);
    final swatches = isDark ? preset.darkPreview : preset.lightPreview;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.greenLight
              : colorScheme.backgroundElevated,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(
            color: isSelected
                ? colorScheme.greenBase
                : colorScheme.strokeFaint,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            _PaletteSwatches(colors: swatches),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          preset.title,
                          style: TextStyles.bodyBold.copyWith(
                            color: colorScheme.textBase,
                          ),
                        ),
                      ),
                      if (preset.isSignature) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.greenBase,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            "Toad Crafted",
                            style: TextStyles.mini.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    preset.subtitle,
                    style: TextStyles.mini.copyWith(
                      color: colorScheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 20,
              color: isSelected
                  ? colorScheme.greenBase
                  : colorScheme.textFaint,
            ),
          ],
        ),
      ),
    );
  }
}

class _PaletteSwatches extends StatelessWidget {
  const _PaletteSwatches({required this.colors});

  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 24,
      child: Stack(
        children: [
          for (var i = 0; i < colors.length; i++)
            Positioned(
              left: i * 10.0,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: colors[i],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.14),
                    width: 1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _IntegratedAppIconCard extends StatelessWidget {
  const _IntegratedAppIconCard({
    required this.currentIconId,
    required this.onSelect,
  });

  final String currentIconId;
  final ValueChanged<AppIcon> onSelect;

  @override
  Widget build(BuildContext context) {
    final colorScheme = getEnteColorScheme(context);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorScheme.backgroundElevated,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: colorScheme.strokeFaint, width: 1),
      ),
      child: Row(
        children: [
          for (final icon in AppIcon.values)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(icon),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: icon.id == currentIconId
                        ? colorScheme.greenLight
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(Radii.sm),
                    border: icon.id == currentIconId
                        ? Border.all(color: colorScheme.greenBase, width: 1.5)
                        : Border.all(color: Colors.transparent, width: 1.5),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipSmoothRect(
                        radius: SmoothBorderRadius(
                          cornerRadius: 14,
                          cornerSmoothing: 1,
                        ),
                        child: Image(
                          width: 54,
                          height: 54,
                          image: AssetImage(icon.path),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        icon.name,
                        style: TextStyles.mini.copyWith(
                          fontWeight: icon.id == currentIconId
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: icon.id == currentIconId
                              ? colorScheme.textBase
                              : colorScheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
