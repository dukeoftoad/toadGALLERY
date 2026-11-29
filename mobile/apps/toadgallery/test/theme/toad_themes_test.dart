import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toadgallery/settings/local_settings.dart';
import 'package:toadgallery/theme/toad_themes.dart';

void main() {
  test('ToadThemePreset persists in LocalSettings and builds valid ThemeData', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = LocalSettings(prefs);

    expect(settings.themePreset, ToadThemePreset.toadClassic);

    for (final preset in ToadThemePreset.values) {
      await settings.setThemePreset(preset);
      expect(settings.themePreset, preset);
      final light = buildToadLightTheme(preset);
      final dark = buildToadDarkTheme(preset);
      expect(light.extension<ToadColorSchemeExtension>(), isNotNull);
      expect(dark.extension<ToadColorSchemeExtension>(), isNotNull);
    }
  });
}
