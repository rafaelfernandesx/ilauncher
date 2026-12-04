import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:installed_apps/installed_apps.dart';

import '../../core/services/app_service.dart';
import '../../core/settings/settings.dart';
import '../../settings/settings_routes.dart';
import '../components/app_menu.dart';
import '../components/custom_app_menu.dart';
import '../components/dock_apps.dart';
import '../components/home_dock.dart';
import '../components/home_metrics.dart';
import '../components/home_page_indicator.dart';
import '../components/home_search_button.dart';
import '../components/home_wallpaper.dart';
import '../components/launcher_search.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _pages = PageController();
  int _currentPage = 0;
  double _verticalDrag = 0;
  bool _searchOpen = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _openSearch() async {
    if (_searchOpen) return;
    _searchOpen = true;
    try {
      await showLauncherSearch(context, apps: AppService.allApps);
    } finally {
      _searchOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0x00000000),
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Color(0x00000000),
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: CupertinoPageScaffold(
        backgroundColor: CupertinoColors.black,
        resizeToAvoidBottomInset: false,
        child: HomeWallpaper(
          wallpaper: Settings.wallpaper,
          child: SafeArea(
            maintainBottomViewPadding: true,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: ValueListenableBuilder<List<AppInfo>>(
                  valueListenable: AppService.apps,
                  builder: (context, apps, _) {
                    final dock = DockApps.select(apps);
                    final dockPackages =
                        dock.map((app) => app.packageName).toSet();
                    final gridApps = apps
                        .where((app) => !dockPackages.contains(app.packageName))
                        .toList();
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final dockIconSize = HomeMetrics.dockIconSize(
                          constraints.maxWidth,
                        );
                        final compact = constraints.maxHeight < 420;
                        return Column(
                          children: [
                            SizedBox(height: compact ? 4 : 12),
                            Expanded(child: _buildPages(gridApps)),
                            SizedBox(
                              height: 44,
                              child: HomeSearchButton(
                                height: 26,
                                onPressed: _openSearch,
                              ),
                            ),
                            if (dock.isNotEmpty)
                              SizedBox(
                                height: dockIconSize + (compact ? 12 : 23),
                                child: HomeDock(
                                  apps: dock,
                                  iconSize: dockIconSize,
                                ),
                              ),
                            SizedBox(height: compact ? 4 : 8),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPages(List<AppInfo> apps) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: HomeMetrics.horizontalPadding,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final metrics = HomeMetrics.gridMetrics(constraints.biggest);
          final itemCount = apps.length + 1;
          final pageCount = (itemCount / metrics.slots).ceil();
          final currentPage = _currentPage.clamp(0, pageCount - 1);
          if (currentPage != _currentPage) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _pages.hasClients && _currentPage >= pageCount) {
                _pages.jumpToPage(currentPage);
                setState(() => _currentPage = currentPage);
              }
            });
          }

          return Column(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragStart: (_) => _verticalDrag = 0,
                  onVerticalDragUpdate: (details) {
                    _verticalDrag += details.primaryDelta ?? 0;
                  },
                  onVerticalDragEnd: (_) {
                    if (_verticalDrag >= 36) _openSearch();
                  },
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: pageCount,
                    onPageChanged: (value) => setState(() {
                      _currentPage = value;
                    }),
                    itemBuilder: (context, page) {
                      final start = page * metrics.slots;
                      return GridView.builder(
                        primary: false,
                        padding: EdgeInsets.zero,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: HomeMetrics.columns,
                          mainAxisExtent: math.max(
                            1.0,
                            (constraints.maxHeight -
                                    HomeMetrics.pageIndicatorHeight) /
                                metrics.rows,
                          ),
                        ),
                        itemCount: math.min(metrics.slots, itemCount - start),
                        itemBuilder: (context, index) {
                          final position = start + index;
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: position == 0
                                ? CustomAppMenu(
                                    iconSize: metrics.iconSize,
                                    label: 'Ajustes',
                                    onTap: SettingsRoutes.pushSettings,
                                    onLongPress: () =>
                                        InstalledApps.openSettings(
                                      'com.rfx.ilauncher',
                                    ),
                                  )
                                : AppMenu(
                                    app: apps[position - 1],
                                    iconSize: metrics.iconSize,
                                    showLabel: true,
                                  ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
              SizedBox(
                height: HomeMetrics.pageIndicatorHeight,
                child: pageCount > 1
                    ? SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: HomePageIndicator(
                          count: pageCount,
                          current: currentPage,
                          onSelected: (page) => _pages.animateToPage(
                            page,
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          );
        },
      ),
    );
  }
}
