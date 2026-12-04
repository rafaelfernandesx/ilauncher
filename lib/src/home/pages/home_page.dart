import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:installed_apps/installed_apps.dart';

import '../../core/services/app_service.dart';
import '../../core/settings/settings.dart';
import '../../settings/settings_routes.dart';
import '../components/app_collection.dart';
import '../components/app_icon_tile.dart';
import '../components/app_library.dart';
import '../components/app_menu.dart';
import '../components/custom_app_menu.dart';
import '../components/home_content_menu.dart';
import '../components/home_date_tile.dart';
import '../components/home_dock.dart';
import '../components/home_grid_page.dart';
import '../components/home_metrics.dart';
import '../components/home_page_indicator.dart';
import '../components/home_page_physics.dart';
import '../components/home_pill_button.dart';
import '../components/home_wallpaper.dart';
import '../components/launcher_search.dart';
import '../home_icon_order.dart';

enum _IconAction {
  open,
  edit,
  dock,
  undock,
  createFolder,
  addToFolder,
  details
}

enum _FolderAction { open, rename, manage, dissolve }

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _pages = PageController();
  final _viewportKey = GlobalKey();
  final _pageIndex = ValueNotifier(0);
  int get _currentPage => _pageIndex.value;
  (List<AppInfo>, HomeIconOrder?)? _layoutKey;
  late HomeIconOrder _visibleOrder;
  late Map<String, AppInfo> _catalog;
  (List<String>, int, bool)? _packingKey;
  late List<List<HomeGridCell>> _packedPages;
  int _pageCount = 1;
  int _gridPageCount = 1;
  int? _dragOrigin;
  double _verticalDrag = 0;
  bool _searchOpen = false;
  bool _editing = false;
  String? _selectedIcon;
  Timer? _edgeTimer;
  int _edgeDirection = 0;

  @override
  void dispose() {
    _edgeTimer?.cancel();
    _pageIndex.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _didChangePage(int page) {
    final previous = _currentPage;
    if (previous == page) return;
    _pageIndex.value = page;
    if (!_editing && (page == _gridPageCount || previous == _gridPageCount)) {
      setState(() {});
    }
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

  Future<void> _saveOrder(HomeIconOrder? order) async {
    final save = HomeOrderStore.save(order);
    setState(() => _selectedIcon = null);
    try {
      if (await save) return;
    } catch (_) {
      // The visible arrangement still works for the current session.
    }
    if (mounted) {
      InstalledApps.toast('Não foi possível salvar a organização.', true);
    }
  }

  void _move(String icon, IconArea area, String? target) {
    final order = _currentOrder;
    final moved = order.folders.containsKey(target) && order.isApp(icon)
        ? order.addToFolder(target!, icon)
        : order.move(icon, area, target);
    if (!identical(order, moved)) unawaited(_saveOrder(moved));
  }

  HomeIconOrder get _currentOrder {
    final apps = AppService.allApps;
    final saved = HomeOrderStore.current;
    // The first render can precede the native app query.
    if (apps.isEmpty && saved != null) return saved;
    return HomeIconOrder.resolve(apps, saved);
  }

  void _setEditing(bool editing) {
    _stopEdgePaging();
    setState(() {
      _editing = editing;
      _selectedIcon = null;
    });
  }

  Future<void> _openIcon(AppInfo? app) async {
    if (app == null) {
      SettingsRoutes.pushSettings();
    } else if (await InstalledApps.startApp(app.packageName) != true &&
        mounted) {
      InstalledApps.toast('Não foi possível abrir ${app.name}.', true);
    }
  }

  Future<void> _showIconOptions(AppInfo? app, IconArea area) async {
    final order = _currentOrder;
    final action = await showCupertinoModalPopup<_IconAction>(
      context: context,
      builder: (context) {
        Widget option(String label, _IconAction action, IconData icon) {
          return CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context, action),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 19),
                const SizedBox(width: 8),
                Flexible(child: Text(label)),
              ],
            ),
          );
        }

        return CupertinoActionSheet(
          title: Text(app?.name ?? 'Ajustes'),
          actions: [
            option('Abrir', _IconAction.open,
                CupertinoIcons.arrow_up_right_square),
            option('Editar Tela de Início', _IconAction.edit,
                CupertinoIcons.square_grid_2x2),
            if (app != null && area == IconArea.dock)
              option('Retirar do dock', _IconAction.undock,
                  CupertinoIcons.minus_circle)
            else if (app != null &&
                order.dock.length < HomeIconOrder.dockCapacity)
              option('Adicionar ao dock', _IconAction.dock,
                  CupertinoIcons.plus_circle),
            if (app != null) ...[
              option('Criar pasta', _IconAction.createFolder,
                  CupertinoIcons.folder_badge_plus),
              if (order.folders.isNotEmpty)
                option('Mover para pasta', _IconAction.addToFolder,
                    CupertinoIcons.folder),
            ],
            option('Informações do app', _IconAction.details,
                CupertinoIcons.info_circle),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
        );
      },
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _IconAction.open:
        await _openIcon(app);
      case _IconAction.edit:
        _setEditing(true);
      case _IconAction.dock:
        _move(app!.packageName, IconArea.dock, null);
      case _IconAction.undock:
        _move(app!.packageName, IconArea.grid, null);
      case _IconAction.createFolder:
        await _createFolder(app!.packageName);
      case _IconAction.addToFolder:
        await _chooseFolder(app!.packageName);
      case _IconAction.details:
        InstalledApps.openSettings(app?.packageName ?? 'com.rfx.ilauncher');
    }
  }

  Future<void> _createFolder(String app) async {
    final name = await askFolderName(context);
    if (!mounted || name == null) return;
    final id = 'launcher:folder:${DateTime.now().microsecondsSinceEpoch}';
    await _saveOrder(_currentOrder.createFolder(id, name, app));
  }

  Future<void> _chooseFolder(String app) async {
    final choice = await showHomeChoices(
      context,
      title: 'Mover para pasta',
      choices: {
        for (final entry in _currentOrder.folders.entries)
          entry.key: entry.value.name,
      },
    );
    if (mounted && choice != null) {
      await _saveOrder(_currentOrder.addToFolder(choice, app));
    }
  }

  Future<void> _showFolderOptions(String id, HomeFolder folder) async {
    final action = await showHomeChoices(
      context,
      title: folder.name,
      choices: const {
        _FolderAction.open: 'Abrir pasta',
        _FolderAction.rename: 'Renomear pasta',
        _FolderAction.manage: 'Retirar apps da pasta',
        _FolderAction.dissolve: 'Desfazer pasta',
      },
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _FolderAction.open:
        await _openFolder(id);
      case _FolderAction.rename:
        final name = await askFolderName(context, current: folder.name);
        if (mounted && name != null) {
          await _saveOrder(_currentOrder.renameFolder(id, name));
        }
      case _FolderAction.manage:
        await _openFolder(id, managing: true);
      case _FolderAction.dissolve:
        await _saveOrder(_currentOrder.dissolveFolder(id));
    }
  }

  Future<void> _openFolder(String id, {bool managing = false}) async {
    final folder = _currentOrder.folders[id];
    if (folder == null) return;
    final catalog = {
      for (final app in AppService.allApps) app.packageName: app
    };
    final selection = await showAppCollection(
      context,
      title: folder.name,
      apps: folder.apps.map((id) => catalog[id]).whereType<AppInfo>().toList(),
      grid: !managing,
      removable: managing,
    );
    if (!mounted || selection == null) return;
    if (selection.remove) {
      await _saveOrder(
          _currentOrder.removeFromFolder(id, selection.app.packageName));
    } else {
      await _openIcon(selection.app);
    }
  }

  Future<void> _chooseWidget() async {
    final order = _currentOrder;
    final choice = await showHomeChoices(
      context,
      title: 'Widgets da Tela de Início',
      choices: {
        for (final kind in HomeWidgetKind.values)
          kind:
              '${order.grid.contains(kind.id) ? 'Remover' : 'Adicionar'} ${kind.label}',
      },
    );
    if (!mounted || choice == null) return;
    final wasPresent = _currentOrder.grid.contains(choice.id);
    await _saveOrder(_currentOrder.toggleWidget(choice));
    if (mounted && !wasPresent) await _goToPage(0);
  }

  Future<void> _goToPage(int index) async {
    if (_pages.hasClients && index >= 0 && index < _pageCount) {
      _dragOrigin = null;
      await _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _stopEdgePaging() {
    _edgeTimer?.cancel();
    _edgeTimer = null;
    _edgeDirection = 0;
  }

  void _trackDraggedIcon(DragUpdateDetails details) {
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (viewport is! RenderBox) return;
    final point = viewport.globalToLocal(details.globalPosition);
    final inside = point.dy >= 0 && point.dy < viewport.size.height;
    const edgeWidth = 25.0;
    var direction = 0;
    if (inside && point.dx <= edgeWidth) {
      direction = -1;
    } else if (inside && point.dx >= viewport.size.width - edgeWidth) {
      direction = 1;
    }
    if (_edgeDirection == direction) return;
    _stopEdgePaging();
    _edgeDirection = direction;
    if (direction != 0) _scheduleEdgePage();
  }

  void _scheduleEdgePage() {
    late final Timer timer;
    timer = Timer(const Duration(milliseconds: 430), () async {
      final direction = _edgeDirection;
      final next = _currentPage + direction;
      if (!mounted || direction == 0 || next < 0 || next >= _pageCount) return;
      await _goToPage(next);
      if (mounted && identical(_edgeTimer, timer)) _scheduleEdgePage();
    });
    _edgeTimer = timer;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_editing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _editing) _setEditing(false);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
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
                    builder: (context, apps, _) => _buildLayout(apps),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLayout(List<AppInfo> apps) {
    final layoutKey = (apps, HomeOrderStore.current);
    if (_layoutKey != layoutKey) {
      _layoutKey = layoutKey;
      _catalog = {for (final app in apps) app.packageName: app};
      _visibleOrder = HomeIconOrder.resolve(apps, layoutKey.$2);
    }
    final catalog = _catalog;
    final order = _visibleOrder;
    final inLibrary = !_editing && _currentPage == _gridPageCount;
    return LayoutBuilder(
      builder: (context, constraints) {
        final dockIconSize = HomeMetrics.dockIconSize(constraints.maxWidth);
        final compact = constraints.maxHeight < 420;
        final dockSlots =
            _editing ? HomeIconOrder.dockCapacity : order.dock.length;
        return Column(
          children: [
            SizedBox(height: compact ? 4 : 12),
            Expanded(child: _buildPages(order, catalog)),
            SizedBox(
              height: 44,
              child: _editing
                  ? _buildEditBar()
                  : HomePillButton(
                      height: 26,
                      label: inLibrary ? 'Tela de Início' : 'Buscar',
                      icon: inLibrary
                          ? CupertinoIcons.house
                          : CupertinoIcons.search,
                      onPressed: inLibrary ? () => _goToPage(0) : _openSearch,
                    ),
            ),
            if (dockSlots > 0)
              SizedBox(
                height: dockIconSize + (compact ? 12 : 23),
                child: HomeDock(
                  iconSize: dockIconSize,
                  children: [
                    for (var i = 0; i < dockSlots; i++)
                      _buildSlot(
                        i < order.dock.length ? order.dock[i] : null,
                        order,
                        catalog,
                        IconArea.dock,
                        dockIconSize,
                      ),
                  ],
                ),
              ),
            SizedBox(height: compact ? 4 : 8),
          ],
        );
      },
    );
  }

  Widget _buildEditBar() => Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: HomeMetrics.horizontalPadding),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: CupertinoButton(
                foregroundColor: CupertinoColors.white,
                color: const Color(0xAA272430),
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                borderRadius: BorderRadius.circular(18),
                onPressed: _chooseWidget,
                child: Semantics(
                  label: 'Widgets',
                  child: const Icon(CupertinoIcons.plus, size: 20),
                ),
              ),
            ),
            Flexible(
              child: CupertinoButton(
                color: const Color(0xAA272430),
                minimumSize: const Size(0, 36),
                borderRadius: BorderRadius.circular(18),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                foregroundColor: CupertinoColors.white,
                onPressed: _confirmReset,
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Ordem padrão'),
                ),
              ),
            ),
            Flexible(
              child: CupertinoButton(
                color: const Color(0xAA272430),
                minimumSize: const Size(0, 36),
                borderRadius: BorderRadius.circular(18),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                foregroundColor: CupertinoColors.white,
                onPressed: () => _setEditing(false),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Concluído'),
                ),
              ),
            ),
          ],
        ),
      );

  Future<void> _confirmReset() async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Restaurar a ordem padrão?'),
        content: const Text(
            'Os ícones voltarão à ordem inicial e as pastas e widgets serão removidos.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) await _saveOrder(null);
  }

  Widget _buildPages(HomeIconOrder order, Map<String, AppInfo> catalog) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: HomeMetrics.horizontalPadding),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final metrics = HomeMetrics.gridMetrics(constraints.biggest);
          final packingKey = (order.grid, metrics.rows, _editing);
          if (_packingKey != packingKey) {
            _packingKey = packingKey;
            _packedPages =
                layoutHomePages(order.grid, metrics, showEmptySlots: _editing);
          }
          final pages = _packedPages;
          final previousPage = _currentPage;
          final wasInLibrary =
              previousPage == _gridPageCount && _pageCount > _gridPageCount;
          _gridPageCount = pages.length;
          _pageCount = _gridPageCount + (_editing ? 0 : 1);
          final currentPage = switch (wasInLibrary && !_editing) {
            true => _gridPageCount,
            false => previousPage.clamp(0, _gridPageCount - 1),
          };
          final libraryVisible = currentPage == _gridPageCount;
          if (currentPage != _currentPage) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted &&
                  _pages.hasClients &&
                  _currentPage == previousPage) {
                final target = currentPage.clamp(0, _pageCount - 1);
                _pages.jumpToPage(target);
                _didChangePage(target);
              }
            });
          }

          return Column(
            children: [
              Expanded(
                child: GestureDetector(
                  key: _viewportKey,
                  behavior: HitTestBehavior.opaque,
                  onLongPress: _editing || libraryVisible
                      ? null
                      : () => _setEditing(true),
                  onVerticalDragStart: _editing || libraryVisible
                      ? null
                      : (_) => _verticalDrag = 0,
                  onVerticalDragUpdate: _editing || libraryVisible
                      ? null
                      : (details) => _verticalDrag += details.primaryDelta ?? 0,
                  onVerticalDragEnd: _editing || libraryVisible
                      ? null
                      : (_) {
                          if (_verticalDrag >= 36) unawaited(_openSearch());
                        },
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification.depth != 0) return false;
                      if (notification is ScrollStartNotification &&
                          notification.dragDetails != null) {
                        _dragOrigin = _pages.page?.round();
                      } else if (notification is ScrollEndNotification) {
                        _dragOrigin = null;
                      }
                      return false;
                    },
                    child: PageView.builder(
                      controller: _pages,
                      dragStartBehavior: DragStartBehavior.down,
                      pageSnapping: false,
                      physics: HomePagePhysics(
                        dragOrigin: () => _dragOrigin,
                        parent: const ClampingScrollPhysics(),
                      ),
                      itemCount: _pageCount,
                      onPageChanged: _didChangePage,
                      itemBuilder: (context, page) {
                        if (page == pages.length) {
                          return AppLibrary(
                            apps: catalog.values.toList(),
                            onSearch: _openSearch,
                            onOpen: _openIcon,
                          );
                        }
                        return HomeGridPage(
                          cells: pages[page],
                          rows: metrics.rows,
                          tileBuilder: (id) => _buildSlot(
                            id,
                            order,
                            catalog,
                            IconArea.grid,
                            metrics.iconSize,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: HomeMetrics.pageIndicatorHeight,
                child: _pageCount > 1
                    ? SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: ValueListenableBuilder<int>(
                          valueListenable: _pageIndex,
                          builder: (context, page, _) => HomePageIndicator(
                            count: _pageCount,
                            current: page.clamp(0, _pageCount - 1),
                            onSelected: _goToPage,
                            libraryLast: !_editing,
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

  Widget _buildSlot(
    String? id,
    HomeIconOrder order,
    Map<String, AppInfo> catalog,
    IconArea area,
    double iconSize,
  ) {
    final app = catalog[id];
    final folder = order.folders[id];
    final kind = HomeWidgetKind.fromId(id);
    final showLabel = area == IconArea.grid;
    Widget tile;
    if (id == null) {
      tile = Icon(
        CupertinoIcons.plus,
        color: CupertinoColors.white.withValues(alpha: 0.55),
        size: 19,
        semanticLabel: 'Posição livre',
      );
    } else if (kind != null) {
      tile = HomeDateTile(
        kind: kind,
        onTap: _editing ? () => _tapSlot(id, area) : null,
      );
    } else if (folder != null) {
      tile = HomeFolderTile(
        size: iconSize,
        name: folder.name,
        apps:
            folder.apps.map((id) => catalog[id]).whereType<AppInfo>().toList(),
        onTap: _editing ? () => _tapSlot(id, area) : () => _openFolder(id),
        onLongPress: _editing ? null : () => _showFolderOptions(id, folder),
      );
    } else if (app == null) {
      tile = CustomAppMenu(
        iconSize: iconSize,
        label: 'Ajustes',
        onTap:
            _editing ? () => _tapSlot(id, area) : SettingsRoutes.pushSettings,
        onLongPress: _editing ? null : () => _showIconOptions(null, area),
      );
    } else {
      tile = AppMenu(
        app: app,
        iconSize: iconSize,
        showLabel: showLabel,
        onTap: _editing ? () => _tapSlot(id, area) : () => _openIcon(app),
        onLongPress: _editing ? null : () => _showIconOptions(app, area),
      );
    }
    if (kind != null) {
      tile = SizedBox.expand(child: tile);
    }
    if (!_editing) {
      return Center(
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3), child: tile));
    }
    return DragTarget<String>(
      onWillAcceptWithDetails: (details) =>
          details.data != id &&
          (area == IconArea.grid || order.isApp(details.data)),
      onAcceptWithDetails: (details) => _move(details.data, area, id),
      builder: (context, candidates, _) {
        final active =
            candidates.isNotEmpty || (id != null && _selectedIcon == id);
        return Container(
          margin: const EdgeInsets.all(3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? const Color(0x35FFFFFF) : null,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: Color(active ? 0xCBFFFFFF : 0x40FFFFFF)),
          ),
          child: id == null
              ? GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _tapSlot(null, area),
                  child: SizedBox.expand(child: Center(child: tile)),
                )
              : Draggable<String>(
                  data: id,
                  maxSimultaneousDrags: 1,
                  rootOverlay: true,
                  onDragUpdate: _trackDraggedIcon,
                  onDragCompleted: _stopEdgePaging,
                  onDraggableCanceled: (_, __) => _stopEdgePaging(),
                  feedback: app == null
                      ? SizedBox(
                          width: kind != null ? iconSize * 2 : iconSize + 12,
                          height: kind != null ? iconSize * 2 : iconSize + 22,
                          child: tile,
                        )
                      : AppIconTile(size: iconSize * 1.1, app: app),
                  childWhenDragging: Opacity(opacity: 0.24, child: tile),
                  child: tile,
                ),
        );
      },
    );
  }

  void _tapSlot(String? id, IconArea area) {
    final selected = _selectedIcon;
    if (selected == null || selected == id) {
      setState(() => _selectedIcon = selected == id ? null : id);
    } else {
      _move(selected, area, id);
    }
  }
}
