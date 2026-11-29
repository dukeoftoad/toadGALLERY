import "dart:io";

import "package:dio/dio.dart";
import "package:ente_components/ente_components.dart";
import "package:ente_strings/ente_strings.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:flutter_test/flutter_test.dart";
import "package:package_info_plus/package_info_plus.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:toadgallery/core/configuration.dart";
import "package:toadgallery/core/error-reporting/super_logging.dart";
import "package:toadgallery/core/event_bus.dart";
import "package:toadgallery/ente_theme_data.dart";
import "package:toadgallery/events/user_details_changed_event.dart";
import "package:toadgallery/service_locator.dart";
import "package:toadgallery/services/account/user_service.dart";
import "package:toadgallery/ui/settings/security/security_settings_page.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const email = "person@example.com";
  final requests = <(RequestOptions, RequestInterceptorHandler)>[];

  setUpAll(() async {
    const paths = MethodChannel("plugins.flutter.io/path_provider");
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final directory = await Directory.systemTemp.createTemp(
      "security-settings",
    );
    messenger.setMockMethodCallHandler(paths, (_) async => directory.path);
    addTearDown(() async {
      messenger.setMockMethodCallHandler(paths, null);
      await directory.delete(recursive: true);
    });
    SharedPreferences.setMockInitialValues({
      Configuration.emailKey: email,
      Configuration.userIDKey: 1,
      Configuration.hasSecureTokenKey: true,
    });
    FlutterSecureStorage.setMockInitialValues({
      Configuration.tokenKey: "token",
      Configuration.keyKey: "a2V5",
    });
    final preferences = await SharedPreferences.getInstance();
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => requests.add((options, handler)),
        ),
      );
    ServiceLocator.instance.init(
      preferences,
      dio,
      Dio(),
      Dio(),
      PackageInfo(
        appName: "Photos",
        packageName: "photos",
        version: "1.0.0",
        buildNumber: "1",
      ),
    );
    SuperLogging.appVersion = "test";
    await SuperLogging.main();
    await Configuration.instance.init(preferences);
    await UserService.instance.init();
  });

  setUp(() async {
    requests.clear();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(UserService.keyHasEnabledTwoFactor, true);
  });

  testWidgets(
    "local-only security page hides the two-factor row and does not fetch it",
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: lightThemeData,
          localizationsDelegates: StringsLocalizations.localizationsDelegates,
          supportedLocales: StringsLocalizations.supportedLocales,
          home: const SecuritySettingsPage(),
        ),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(SecuritySettingsPage));
      // Even with a configured account and a cached two-factor flag, the
      // account security section is not part of the local-only gallery.
      expect(UserService.instance.hasEnabledTwoFactor(), isTrue);
      expect(
        find.widgetWithText(SettingsItem, context.strings.twofactor),
        findsNothing,
      );
      expect(
        find.widgetWithText(
          SettingsItem,
          context.strings.emailVerificationToggle,
        ),
        findsNothing,
      );
      expect(
        find.widgetWithText(SettingsItem, context.strings.passkey),
        findsNothing,
      );
      expect(
        find.widgetWithText(SettingsItem, context.strings.activeSessions),
        findsNothing,
      );
      expect(
        find.widgetWithText(SettingsItem, context.strings.appLock),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(SettingsItem, context.strings.crashReporting),
        findsOneWidget,
      );
      // No two-factor status is fetched from the server.
      expect(requests, isEmpty);
    },
  );

  testWidgets(
    "outside user details changes do not trigger a two-factor refetch",
    (tester) async {
      final userService = UserService.instance;
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(UserService.keyHasEnabledTwoFactor);

      await tester.pumpWidget(
        MaterialApp(
          theme: lightThemeData,
          localizationsDelegates: StringsLocalizations.localizationsDelegates,
          supportedLocales: StringsLocalizations.supportedLocales,
          home: const SecuritySettingsPage(),
        ),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(SecuritySettingsPage));
      final row = find.widgetWithText(SettingsItem, context.strings.twofactor);
      expect(row, findsNothing);
      expect(requests, isEmpty);

      // The page listens for user detail changes, but without the account
      // security section it neither fetches nor renders a two-factor status.
      Bus.instance.fire(UserDetailsChangedEvent());
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      expect(
        find.widgetWithText(SettingsItem, context.strings.appLock),
        findsOneWidget,
      );
      expect(userService.hasEnabledTwoFactor(), isNull);
      expect(requests, isEmpty);
    },
  );
}
