import "package:ente_components/ente_components.dart";
import "package:ente_components/hugeicons.dart";
import "package:ente_strings/ente_strings.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:logging/logging.dart";
import "package:toadgallery/ui/notification/toast.dart";
import "package:toadgallery/utils/email_util.dart";
import "package:url_launcher/url_launcher.dart";

class ReportIssuePage extends StatefulWidget {
  const ReportIssuePage({super.key});

  @override
  State<ReportIssuePage> createState() => _ReportIssuePageState();
}

class _ReportIssuePageState extends State<ReportIssuePage> {
  static final _logger = Logger("ReportIssuePage");
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _attachLogs = true;
  bool _isSending = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.strings;
    final colors = context.componentColors;
    final subjectHasText = _subjectController.text.isNotEmpty;
    final descriptionHasText = _descriptionController.text.isNotEmpty;

    Widget copyIcon() => HugeIcon(
      icon: HugeIcons.strokeRoundedCopy01,
      size: IconSizes.small,
      color: colors.textLighter,
      strokeWidth: 1.6,
    );

    return SettingsPageScaffold(
      title: l10n.reportAnIssue,
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      l10n.sendToEmail(email: "https://github.com/dukeoftoad/toadGALLERY/issues"),
                      textAlign: TextAlign.center,
                      style: TextStyles.mini.copyWith(color: colors.textLight),
                    ),
                  ),
                  IconButtonComponent(
                    icon: const HugeIcon(icon: HugeIcons.strokeRoundedCopy01),
                    variant: IconButtonComponentVariant.unfilled,
                    shouldSurfaceExecutionStates: false,
                    tooltip: l10n.copyEmailAddress,
                    size: 32,
                    iconSize: IconSizes.small,
                    onTap: () => _copyToClipboard("https://github.com/dukeoftoad/toadGALLERY/issues"),
                  ),
                ],
              ),
              const SizedBox(height: Spacing.md),
              ButtonComponent(
                label: l10n.continueInMailApp,
                isDisabled: _isSending,
                shouldSurfaceExecutionStates: false,
                onTap: _onSend,
              ),
            ],
          ),
        ),
      ),
      children: [
        TextInputComponent(
          label: l10n.subject,
          hintText: l10n.oneLineAboutTheIssue,
          controller: _subjectController,
          textCapitalization: TextCapitalization.sentences,
          maxLines: 1,
          onChanged: (_) => setState(() {}),
          suffix: subjectHasText ? copyIcon() : null,
          onSuffixTap: subjectHasText
              ? () => _copyToClipboard(_subjectController.text)
              : null,
        ),
        const SizedBox(height: 16),
        TextInputComponent(
          label: l10n.description,
          hintText: l10n.detailsAboutTheIssue,
          controller: _descriptionController,
          textCapitalization: TextCapitalization.sentences,
          maxLines: 6,
          minLines: 6,
          onChanged: (_) => setState(() {}),
          suffix: descriptionHasText ? copyIcon() : null,
          onSuffixTap: descriptionHasText
              ? () => _copyToClipboard(_descriptionController.text)
              : null,
        ),
        const SizedBox(height: 16),
        MenuComponent(
          title: l10n.attachLogs,
          subtitle: l10n.attachLogsHelper,
          subtitleMaxLines: 2,
          trailing: ToggleSwitchComponent(
            selected: _attachLogs,
            onChanged: (_) {
              setState(() {
                _attachLogs = !_attachLogs;
              });
            },
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Future<void> _copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      showShortToast(context, context.strings.copied);
    }
  }

  Future<void> _onSend() async {
    if (_isSending) {
      return;
    }
    final l10n = context.strings;
    final subject = _subjectController.text.trim();
    final description = _descriptionController.text.trim();
    if (subject.isEmpty) {
      showShortToast(context, l10n.pleaseEnterASubject);
      return;
    }
    if (description.isEmpty) {
      showShortToast(context, l10n.pleaseEnterADescription);
      return;
    }

    setState(() {
      _isSending = true;
    });

    try {
      final deviceInfo = await getSupportDeviceInfo();
      final body = buildSupportEmailBody(
        message: description,
        deviceInfo: deviceInfo,
      );

      if (_attachLogs) {
        if (!mounted) return;
        await getZippedLogsFile(
          context,
          reportText: buildSupportReportText(
            to: "https://github.com/dukeoftoad/toadGALLERY/issues",
            subject: subject,
            body: body,
          ),
        );
      }

      final issueUri = Uri.https(
        "github.com",
        "/dukeoftoad/toadGALLERY/issues/new",
        {"title": subject, "body": body},
      );
      final launched = await launchUrl(
        issueUri,
        mode: LaunchMode.externalApplication,
      );
      if (launched && mounted) {
        Navigator.of(context).pop();
        return;
      }
    } catch (e, s) {
      _logger.severe("Failed to report issue", e, s);
      if (mounted) {
        showShortToast(context, l10n.somethingWentWrong);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }
}
