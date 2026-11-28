import 'dart:ui';

class ChangeLogStrings {
  final List<ChangeLogEntryStrings> entries;

  const ChangeLogStrings({required this.entries});

  static ChangeLogStrings? maybeForLocale(
    Locale locale, {
    bool isLocalGallery = false,
    required bool isAndroid,
  }) {
    final key = locale.countryCode != null && locale.countryCode!.isNotEmpty
        ? '${locale.languageCode}_${locale.countryCode}'
        : locale.languageCode;
    final strings =
        _translations[key] ??
        _translations[locale.languageCode] ??
        _translations['en'];

    if (strings == null) {
      return null;
    }

    return strings.forAudience(
      isLocalGallery: isLocalGallery,
      isAndroid: isAndroid,
    );
  }

  ChangeLogStrings? forAudience({
    bool isLocalGallery = false,
    required bool isAndroid,
  }) {
    final visibleEntries = entries
        .where((entry) => !entry.isAndroidOnly || isAndroid)
        .where((entry) => !entry.isIOSOnly || !isAndroid)
        .where(
          (entry) =>
              isLocalGallery ? !entry.isOnlineOnly : !entry.isLocalGalleryOnly,
        )
        .toList(growable: false);
    return visibleEntries.isEmpty
        ? null
        : ChangeLogStrings(entries: visibleEntries);
  }

  static bool hasContentForLocale(
    Locale locale, {
    bool isLocalGallery = false,
    required bool isAndroid,
  }) {
    return maybeForLocale(
          locale,
          isLocalGallery: isLocalGallery,
          isAndroid: isAndroid,
        ) !=
        null;
  }

  static const Map<String, ChangeLogStrings> _translations = {
    'en': ChangeLogStrings(
      entries: [
        ChangeLogEntryStrings(
          title: 'Local-first Sage & Forest Green UI',
          description:
              'Redesigned surfaces, floating navigation bar, and custom toadGALLERY icon & wordmark.',
        ),
        ChangeLogEntryStrings(
          title: 'On-device Face & Magic Search',
          description:
              'Search your local library by people, objects, scenes, and text completely offline.',
        ),
        ChangeLogEntryStrings(
          title: 'Android photo picker',
          description:
              'When attaching photos or videos in another app using toadGALLERY as the photo picker, you can explore your gallery, search your library, and browse albums.',
          isAndroidOnly: true,
        ),
      ],
    ),
  };
}

class ChangeLogEntryStrings {
  final String title;
  final String description;
  final bool isOnlineOnly;
  final bool isLocalGalleryOnly;
  final bool isAndroidOnly;
  final bool isIOSOnly;

  const ChangeLogEntryStrings({
    required this.title,
    required this.description,
    this.isOnlineOnly = false,
    this.isLocalGalleryOnly = false,
    this.isAndroidOnly = false,
    this.isIOSOnly = false,
  }) : assert(!(isOnlineOnly && isLocalGalleryOnly)),
       assert(!(isAndroidOnly && isIOSOnly));
}
