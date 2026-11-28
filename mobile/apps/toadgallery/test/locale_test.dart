import 'package:ente_strings/ente_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toadgallery/locale.dart';

void main() {
  setUp(() => autoDetectedLocale = null);

  test("memory lane translations retain the styled now placeholder", () {
    for (final locale in StringsLocalizations.supportedLocales) {
      final strings = lookupStringsLocalizations(locale);
      final caption = strings.memoryLaneCaptionNow(
        name: "Ashil",
        now: "\uFFFC",
      );
      expect(caption.split("\uFFFC"), hasLength(2), reason: "$locale");
      expect(caption, contains("Ashil"), reason: "$locale");
      expect(strings.memoryLaneNow, isNotEmpty, reason: "$locale");
    }
  });

  test('falls back to English for unsupported locales', () {
    expect(_resolve(const Locale('en')), const Locale('en'));
    expect(_resolve(const Locale('de')), const Locale('en'));
    expect(_resolve(const Locale('pt')), const Locale('en'));
    expect(_resolve(const Locale('zh')), const Locale('en'));
  });

  testWidgets('loads common strings for English', (tester) async {
    const locale = Locale('en');
    late Locale resolvedLocale;
    late String value;

    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: appSupportedLocales,
        localeListResolutionCallback: localResolutionCallBack,
        localizationsDelegates: StringsLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) {
            resolvedLocale = Localizations.localeOf(context);
            value = context.strings.ok;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(resolvedLocale, locale);
    expect(value, lookupStringsLocalizations(locale).ok);
  });
}

Locale _resolve(Locale locale) =>
    localResolutionCallBack([locale], appSupportedLocales);
