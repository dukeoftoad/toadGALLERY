import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toadgallery/app_mode.dart';
import 'package:toadgallery/services/review_service.dart';
import 'package:toadgallery/services/update_service.dart';
import 'package:toadgallery/settings/local_settings.dart';

void main() {
  group('Offline mode & ToadGallery release metadata', () {
    test('LocalSettings stays in AppMode.localGallery', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final settings = LocalSettings(prefs);

      expect(settings.appMode, AppMode.localGallery);
      expect(settings.isAppModeSet, isTrue);

      await settings.setAppMode(AppMode.enteGallery);
      expect(settings.appMode, AppMode.localGallery);
      expect(settings.isLocalGalleryMode, isTrue);
    });

    test('LatestVersionInfo.fromGitHubRelease parses APK asset', () {
      final info = LatestVersionInfo.fromGitHubRelease({
        'tag_name': 'v1.2.2',
        'prerelease': false,
        'body': '- Local ML manifest\n- Offline polish',
        'html_url': 'https://github.com/dukeoftoad/toadGALLERY/releases/v1.2.2',
        'assets': [
          {
            'name': 'ToadGallery-v1.2.2.apk',
            'browser_download_url':
                'https://github.com/dukeoftoad/toadGALLERY/releases/download/v1.2.2/ToadGallery-v1.2.2.apk',
            'size': 42000000,
          },
        ],
      });

      expect(info.name, '1.2.2');
      expect(info.size, 42000000);
      expect(info.url, endsWith('ToadGallery-v1.2.2.apk'));
      expect(info.changelog, ['- Local ML manifest', '- Offline polish']);
      expect(UpdateService.isNewerSemver('1.2.2', '1.2.1'), isTrue);
      expect(UpdateService.isNewerSemver('1.2.1', '1.2.1'), isFalse);
    });

    test('ReviewService points to ToadGallery repository', () {
      expect(ReviewService.url, 'https://github.com/dukeoftoad/toadGALLERY');
    });
  });
}
