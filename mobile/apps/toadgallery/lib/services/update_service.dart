import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toadgallery/core/constants.dart';
import 'package:toadgallery/core/network/network.dart';
import "package:toadgallery/services/language_service.dart";
import 'package:toadgallery/services/notification_service.dart';
import 'package:toadgallery/ui/notification/update/change_log_strings.dart';

enum ChangeLogAction { skip, consumeWithoutShowing, show }

class UpdateService {
  static const kUpdateAvailableShownTimeKey = "update_available_shown_time_key";
  static const _updateNotificationsEnabledKey = "update_notifications_enabled";
  static const changeLogVersionKey = "update_change_log_key";
  static const currentChangeLogVersion = 63;

  LatestVersionInfo? _latestVersion;
  final _logger = Logger("UpdateService");
  final PackageInfo _packageInfo;
  final SharedPreferences _prefs;

  UpdateService(SharedPreferences prefs, PackageInfo packageInfo)
    : _prefs = prefs,
      _packageInfo = packageInfo {
    debugPrint("UpdateService constructor");
  }

  Future<bool> shouldShowChangeLog() async {
    final lastShownAtVersion = _prefs.getInt(changeLogVersionKey);
    if (lastShownAtVersion == null) {
      // Fresh installs have no earlier version whose changelog should be shown.
      await hideChangeLog();
      return false;
    }
    return lastShownAtVersion < currentChangeLogVersion;
  }

  Future<ChangeLogAction> getChangeLogAction({
    required Locale locale,
    required bool isLocalGallery,
    required bool isSignedIn,
  }) async {
    if (!await shouldShowChangeLog()) {
      return ChangeLogAction.skip;
    }

    if (!(isLocalGallery || isSignedIn)) {
      return ChangeLogAction.skip;
    }

    return ChangeLogStrings.hasContentForLocale(
          locale,
          isLocalGallery: isLocalGallery,
          isAndroid: Platform.isAndroid,
        )
        ? ChangeLogAction.show
        : ChangeLogAction.consumeWithoutShowing;
  }

  Future<bool> hideChangeLog() async {
    return _prefs.setInt(changeLogVersionKey, currentChangeLogVersion);
  }

  Future<bool> shouldUpdate() async {
    _latestVersion = null;
    if (!isIndependent()) {
      return false;
    }
    try {
      _latestVersion = await _getLatestVersionInfo();
      if (_latestVersion!.code > 0) {
        final currentVersionCode = int.tryParse(_packageInfo.buildNumber) ?? 0;
        return currentVersionCode < _latestVersion!.code;
      }
      return isNewerSemver(_latestVersion!.name, _packageInfo.version);
    } catch (e) {
      _logger.severe(e);
      return false;
    }
  }

  static bool isNewerSemver(String remoteVersion, String currentVersion) {
    List<int> parse(String v) => v
        .replaceFirst(RegExp(r'^v'), '')
        .split(RegExp(r'[+-]'))
        .first
        .split('.')
        .map((s) => int.tryParse(s) ?? 0)
        .toList();
    final r = parse(remoteVersion);
    final c = parse(currentVersion);
    final len = r.length > c.length ? r.length : c.length;
    for (var i = 0; i < len; i++) {
      final rv = i < r.length ? r[i] : 0;
      final cv = i < c.length ? c[i] : 0;
      if (rv != cv) return rv > cv;
    }
    return false;
  }

  bool shouldForceUpdate(LatestVersionInfo info) {
    if (!isIndependent()) {
      return false;
    }
    try {
      final currentVersionCode = int.parse(_packageInfo.buildNumber);
      return currentVersionCode < info.lastSupportedVersionCode;
    } catch (e) {
      _logger.severe(e);
      return false;
    }
  }

  LatestVersionInfo? getLatestVersionInfo() {
    return _latestVersion;
  }

  bool get updateNotificationsEnabled =>
      _prefs.getBool(_updateNotificationsEnabledKey) ?? true;

  Future<void> setUpdateNotificationsEnabled(bool enabled) async {
    await _prefs.setBool(_updateNotificationsEnabledKey, enabled);
  }

  Future<bool> shouldShowUpdateNotification() async {
    final shouldUpdate = await this.shouldUpdate();

    if (!shouldUpdate || _latestVersion == null) {
      return false;
    }
    if (shouldForceUpdate(_latestVersion!)) {
      return true;
    }
    if (!updateNotificationsEnabled) {
      return false;
    }

    final lastNotificationShownTime =
        _prefs.getInt(kUpdateAvailableShownTimeKey) ?? 0;
    final now = DateTime.now().microsecondsSinceEpoch;
    final hasBeenThresholdDaysSinceLastNotification =
        (now - lastNotificationShownTime) >
        ((_latestVersion!.shouldNotify ? 1 : 3) * microSecondsInDay);

    return hasBeenThresholdDaysSinceLastNotification;
  }

  Future<void> showUpdateNotification() async {
    if (await shouldShowUpdateNotification()) {
      final s = await LanguageService.locals;
      // ignore: unawaited_futures
      NotificationService.instance.showNotification(
        s.updateAvailable,
        s.clickToInstallOurBestVersionYet,
      );
      await resetUpdateAvailableShownTime();
    } else {
      _logger.info("Debouncing notification");
    }
  }

  Future<void> resetUpdateAvailableShownTime() {
    return _prefs.setInt(
      kUpdateAvailableShownTimeKey,
      DateTime.now().microsecondsSinceEpoch,
    );
  }

  Future<LatestVersionInfo> _getLatestVersionInfo() async {
    final response = await NetworkClient.instance.getDio().get(
      "https://api.github.com/repos/dukeoftoad/toadGALLERY/releases/latest",
    );
    return LatestVersionInfo.fromGitHubRelease(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  bool isIndependent() {
    if (Platform.isIOS) {
      return false;
    }
    if (!kDebugMode &&
        _packageInfo.packageName != "io.ente.photos.independent") {
      return false;
    }
    return true;
  }

  bool isIndependentFlavor() {
    if (Platform.isIOS) {
      return false;
    }
    return _packageInfo.packageName.startsWith("io.ente.photos.independent");
  }

  bool isFDroidFlavor() {
    if (Platform.isIOS) {
      return false;
    }
    return _packageInfo.packageName.startsWith("io.ente.photos.fdroid");
  }

  bool isPlayStoreFlavor() {
    if (Platform.isIOS) {
      return false;
    }
    return !isIndependentFlavor() && !isFDroidFlavor();
  }
}

class LatestVersionInfo {
  final String name;
  final int code;
  final List<String> changelog;
  final bool shouldForceUpdate;
  final int lastSupportedVersionCode;
  final String url;
  final int size;
  final bool shouldNotify;

  LatestVersionInfo(
    this.name,
    this.code,
    this.changelog,
    this.shouldForceUpdate,
    this.lastSupportedVersionCode,
    this.url,
    this.size,
    this.shouldNotify,
  );

  factory LatestVersionInfo.fromMap(Map<String, dynamic> map) {
    return LatestVersionInfo(
      map['name'],
      map['code'],
      List<String>.from(map['changelog']),
      map['shouldForceUpdate'],
      map['lastSupportedVersionCode'] ?? 1,
      map['url'],
      map['size'],
      map['shouldNotify'],
    );
  }

  factory LatestVersionInfo.fromGitHubRelease(Map<String, dynamic> release) {
    final tagName = (release['tag_name'] as String? ?? '').replaceFirst(
      RegExp(r'^v'),
      '',
    );
    final assets = (release['assets'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((a) => Map<String, dynamic>.from(a))
        .toList();
    final apkAsset = assets.firstWhere(
      (a) => (a['name'] as String? ?? '').endsWith('.apk'),
      orElse: () => <String, dynamic>{},
    );
    final body = (release['body'] as String? ?? '')
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    return LatestVersionInfo(
      tagName,
      0,
      body,
      false,
      1,
      (apkAsset['browser_download_url'] as String?) ??
          (release['html_url'] as String? ??
              'https://github.com/dukeoftoad/toadGALLERY/releases'),
      (apkAsset['size'] as int?) ?? 0,
      !(release['prerelease'] as bool? ?? false),
    );
  }
}
