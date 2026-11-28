import "package:ente_components/ente_components.dart";
import "package:ente_components/hugeicons.dart";
import "package:ente_strings/ente_strings.dart";
import "package:flutter/material.dart";
import "package:toadgallery/service_locator.dart";
import "package:toadgallery/theme/ente_theme.dart";
import "package:toadgallery/ui/common/web_page.dart";
import "package:toadgallery/ui/notification/toast.dart";
import "package:toadgallery/ui/notification/update/change_log_page.dart";
import "package:toadgallery/ui/settings/app_update_sheet.dart";
import "package:url_launcher/url_launcher_string.dart";

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  static const _repoUrl = "https://github.com/dukeoftoad/toadGALLERY";
  static const _releasesUrl =
      "https://github.com/dukeoftoad/toadGALLERY/releases";
  static const _issuesUrl = "https://github.com/dukeoftoad/toadGALLERY/issues";

  @override
  Widget build(BuildContext context) {
    final l10n = context.strings;

    return SettingsPageScaffold(
      title: l10n.about,
      children: [
        const _ToadGalleryMasthead(),
        MenuGroupComponent(
          items: [
            SettingsItem(
              title: l10n.whatsNew,
              icon: HugeIcons.strokeRoundedParty,
              showOnlyLoadingState: true,
              onTap: () => showChangeLogSheet(context),
            ),
            SettingsItem(
              title: "Source code",
              subtitle: "github.com/dukeoftoad/toadGALLERY",
              icon: HugeIcons.strokeRoundedSourceCode,
              showOnlyLoadingState: true,
              onTap: () => launchUrlString(
                _repoUrl,
                mode: LaunchMode.externalApplication,
              ),
            ),
            SettingsItem(
              title: "Releases & changelog",
              icon: HugeIcons.strokeRoundedDownload04,
              showOnlyLoadingState: true,
              onTap: () => launchUrlString(
                _releasesUrl,
                mode: LaunchMode.externalApplication,
              ),
            ),
            SettingsItem(
              title: l10n.privacyPolicyTitle,
              icon: HugeIcons.strokeRoundedSecurityCheck,
              showOnlyLoadingState: true,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => WebPage(l10n.privacyPolicyTitle, _repoUrl),
                ),
              ),
            ),
            SettingsItem(
              title: l10n.reportAnIssue,
              icon: HugeIcons.strokeRoundedBug01,
              showOnlyLoadingState: true,
              onTap: () => launchUrlString(
                _issuesUrl,
                mode: LaunchMode.externalApplication,
              ),
            ),
            if (updateService.isIndependent())
              SettingsItem(
                title: l10n.checkForUpdates,
                icon: HugeIcons.strokeRoundedRefresh,
                showOnlyLoadingState: true,
                onTap: () => _checkForUpdates(context),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _checkForUpdates(BuildContext context) async {
    final shouldUpdate = await updateService.shouldUpdate();
    final latestVersion = updateService.getLatestVersionInfo();
    if (!context.mounted) return;
    if (latestVersion == null) {
      showShortToast(context, context.strings.unableToCheckForUpdatesRightNow);
      return;
    }
    if (!shouldUpdate) {
      showShortToast(context, context.strings.youAreOnTheLatestVersion);
      return;
    }
    await showAppUpdateSheet(context, latestVersionInfo: latestVersion);
  }
}

/// toadGALLERY masthead shown at the top of the About page:
/// the toad mark, the wordmark and the tagline, per the v2 design.
class _ToadGalleryMasthead extends StatelessWidget {
  const _ToadGalleryMasthead();

  @override
  Widget build(BuildContext context) {
    final colorScheme = getEnteColorScheme(context);
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colorScheme.greenLight,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colorScheme.greenStroke, width: 1.5),
          ),
          child: Image.asset(
            "assets/toad_icon.png",
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(height: Spacing.md),
        Text(
          "toadGALLERY",
          style: TextStyle(
            fontFamily: "Inter",
            fontSize: 20,
            height: 28 / 20,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
            color: colorScheme.textBase,
          ),
        ),
        const SizedBox(height: Spacing.xs),
        Text(
          "A little home for your moments.",
          style: TextStyle(
            fontFamily: "Inter",
            fontSize: 13,
            height: 18 / 13,
            fontWeight: FontWeight.w500,
            color: colorScheme.textMuted,
          ),
        ),
        const SizedBox(height: Spacing.lg),
      ],
    );
  }
}
