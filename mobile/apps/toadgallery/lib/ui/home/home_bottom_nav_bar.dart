import 'dart:async';

import 'package:ente_components/theme/icon_sizes.dart';
import 'package:ente_components/theme/radii.dart';
import 'package:ente_components/theme/spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:toadgallery/core/event_bus.dart';
import 'package:toadgallery/events/tab_changed_event.dart';
import 'package:toadgallery/models/home_tab.dart';
import "package:toadgallery/models/selected_albums.dart";
import 'package:toadgallery/models/selected_files.dart';
import 'package:toadgallery/theme/ente_theme.dart';
import 'package:toadgallery/ui/tabs/nav_bar.dart';

const double homeBottomNavigationBarHeight = 72;
const double _homeNavButtonPadding = 6;
const double _homeNavItemSpacing = 12;

class HomeBottomNavigationBar extends StatefulWidget {
  const HomeBottomNavigationBar(
    this.selectedFiles,
    this.selectedAlbums, {
    required this.selectedTabIndex,
    required this.showFeed,
    super.key,
  });

  final SelectedFiles selectedFiles;
  final SelectedAlbums selectedAlbums;
  final int selectedTabIndex;
  final bool showFeed;

  @override
  State<HomeBottomNavigationBar> createState() =>
      _HomeBottomNavigationBarState();
}

class _HomeBottomNavigationBarState extends State<HomeBottomNavigationBar> {
  static const Duration _doubleTapWindow = Duration(milliseconds: 350);
  late StreamSubscription<TabChangedEvent> _tabChangedEventSubscription;
  int currentTabIndex = 0;
  int? _lastTapIndex;
  DateTime? _lastTapAt;

  @override
  void initState() {
    super.initState();
    currentTabIndex = widget.selectedTabIndex;
    widget.selectedFiles.addListener(_selectedFilesListener);
    widget.selectedAlbums.addListener(_selectedAlbumsListener);
    _tabChangedEventSubscription = Bus.instance.on<TabChangedEvent>().listen((
      event,
    ) {
      if (event.source != TabChangedEventSource.tabBar) {
        debugPrint(
          '${(TabChangedEvent).toString()} index changed  from '
          '$currentTabIndex to ${event.selectedIndex} via ${event.source}',
        );
        if (mounted) {
          setState(() {
            currentTabIndex = event.selectedIndex;
          });
        }
      } else if (event.source == TabChangedEventSource.tabBar &&
          currentTabIndex == event.selectedIndex) {
        Bus.instance.fire(TabDoubleTapEvent(currentTabIndex));
      }
    });
  }

  @override
  void dispose() {
    _tabChangedEventSubscription.cancel();
    widget.selectedFiles.removeListener(_selectedFilesListener);
    widget.selectedAlbums.removeListener(_selectedAlbumsListener);
    super.dispose();
  }

  void _selectedFilesListener() {
    if (mounted) {
      setState(() {});
    }
  }

  void _selectedAlbumsListener() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onTabChange(int index, {String mode = 'tabChanged'}) {
    if (mode == "OnPressed") {
      _handleSearchTabDoubleTap(index);
    }
    debugPrint("_TabChanged called via method $mode");
    Bus.instance.fire(TabChangedEvent(index, TabChangedEventSource.tabBar));
  }

  void _handleSearchTabDoubleTap(int index) {
    final now = DateTime.now();
    final isRepeatTap =
        _lastTapIndex == index &&
        _lastTapAt != null &&
        now.difference(_lastTapAt!) <= _doubleTapWindow;
    _lastTapIndex = index;
    _lastTapAt = now;
    if (index != searchTabIndex || !isRepeatTap) {
      return;
    }
    if (currentTabIndex != searchTabIndex) {
      Bus.instance.fire(TabDoubleTapEvent(index));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool filesAreSelected = widget.selectedFiles.files.isNotEmpty;
    final bool albumsAreSelected = widget.selectedAlbums.albums.isNotEmpty;

    return SafeArea(
      child: RepaintBoundary(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          height: filesAreSelected || albumsAreSelected
              ? 0
              : homeBottomNavigationBarHeight,
          child: IgnorePointer(
            ignoring: filesAreSelected || albumsAreSelected,
            child: ListView(
              physics: const NeverScrollableScrollPhysics(),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _HomeNavBar(
                      selectedIndex: currentTabIndex,
                      showFeed: widget.showFeed,
                      onTabChange: (index) {
                        _onTabChange(index, mode: "OnPressed");
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeNavBar extends StatelessWidget {
  const _HomeNavBar({
    required this.selectedIndex,
    required this.showFeed,
    required this.onTabChange,
  });

  static const _tabs = [
    _HomeNavTab(
      semanticLabel: 'Home',
      semanticIdentifier: 'ente.photos.tab.home',
      outlineAsset: 'assets/icons/nav_bar/home_outline.svg',
      filledAsset: 'assets/icons/nav_bar/home_filled.svg',
    ),
    _HomeNavTab(
      semanticLabel: 'Albums',
      semanticIdentifier: 'ente.photos.tab.albums',
      outlineAsset: 'assets/icons/nav_bar/albums_outline.svg',
      filledAsset: 'assets/icons/nav_bar/albums_filled.svg',
    ),
    _HomeNavTab(
      semanticLabel: 'Feed',
      semanticIdentifier: 'ente.photos.tab.feed',
      outlineAsset: 'assets/icons/nav_bar/feed_outline.svg',
      filledAsset: 'assets/icons/nav_bar/feed_filled.svg',
    ),
    _HomeNavTab(
      semanticLabel: 'Search',
      semanticIdentifier: 'ente.photos.tab.search',
      outlineAsset: 'assets/icons/nav_bar/search_outline.svg',
      filledAsset: 'assets/icons/nav_bar/search_filled.svg',
    ),
  ];

  final int selectedIndex;
  final bool showFeed;
  final ValueChanged<int> onTabChange;

  @override
  Widget build(BuildContext context) {
    final colorScheme = getEnteColorScheme(context);
    final isDark = EnteTheme.isDark(context);
    final tabIndices = homeTabIndices(showFeed: showFeed);
    final navBackground = isDark
        ? colorScheme.backgroundElevated
        : colorScheme.backgroundElevated2;
    final activePillColor = isDark
        ? colorScheme.backgroundElevated2
        : colorScheme.greenBase;
    final activeIconColor = isDark
        ? colorScheme.primary300
        : Colors.white;
    final inactiveIconColor = colorScheme.textBase;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.lg),
        border: Border.all(color: colorScheme.greenStroke, width: 1),
      ),
      child: GNav(
        curve: Curves.easeOutExpo,
        backgroundColor: navBackground,
        mainAxisAlignment: MainAxisAlignment.center,
        padding: const EdgeInsets.all(_homeNavButtonPadding),
        duration: const Duration(milliseconds: 200),
        gap: 0,
        borderRadius: Radii.lg,
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.08),
            offset: Offset(0, 4),
            blurRadius: 12,
          ),
        ],
        tabBorderRadius: Radii.md,
        tabBackgroundColor: activePillColor,
        haptic: false,
        selectedIndex: tabIndices.indexOf(selectedIndex),
        onTabChange: (index) => onTabChange(tabIndices[index]),
        tabs: List.generate(tabIndices.length, (index) {
          final tabIndex = tabIndices[index];
          final tab = _tabs[tabIndex];
          final isSelected = selectedIndex == tabIndex;
          return GButton(
            margin: EdgeInsets.only(
              left: index == 0 ? Spacing.sm : _homeNavItemSpacing,
              right: index == tabIndices.length - 1
                  ? Spacing.sm
                  : _homeNavItemSpacing,
              top: Spacing.xs,
              bottom: Spacing.xs,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            text: '',
            semanticLabel: tab.semanticLabel,
            semanticIdentifier: tab.semanticIdentifier,
            leading: SizedBox.square(
              dimension: IconSizes.small,
              child: _HomeNavIcon(
                tab: tab,
                selected: isSelected,
                color: isSelected ? activeIconColor : inactiveIconColor,
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _HomeNavIcon extends StatelessWidget {
  const _HomeNavIcon({
    required this.tab,
    required this.selected,
    required this.color,
  });

  final _HomeNavTab tab;
  final bool selected;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colorFilter = ColorFilter.mode(color, BlendMode.srcIn);
    return SvgPicture.asset(
      selected ? tab.filledAsset : tab.outlineAsset,
      width: IconSizes.small,
      height: IconSizes.small,
      colorFilter: colorFilter,
    );
  }
}

class _HomeNavTab {
  const _HomeNavTab({
    required this.semanticLabel,
    required this.semanticIdentifier,
    required this.outlineAsset,
    required this.filledAsset,
  });

  final String semanticLabel;
  final String semanticIdentifier;
  final String outlineAsset;
  final String filledAsset;
}
