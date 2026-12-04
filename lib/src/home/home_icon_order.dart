import 'dart:convert';

import 'package:installed_apps/app_info.dart';

import '../core/services/persist_service.dart';
import 'components/dock_apps.dart';

enum IconArea { grid, dock }

enum HomeWidgetKind {
  clock('launcher:widget:clock', 'Relógio'),
  calendar('launcher:widget:calendar', 'Calendário');

  const HomeWidgetKind(this.id, this.label);

  final String id;
  final String label;

  static HomeWidgetKind? fromId(String? id) =>
      values.where((kind) => kind.id == id).firstOrNull;
}

class HomeFolder {
  const HomeFolder(this.name, this.apps);

  final String name;
  final List<String> apps;
}

class HomeIconOrder {
  const HomeIconOrder({
    required this.grid,
    required this.dock,
    this.folders = const {},
  });

  static const settings = 'launcher:settings';
  static const dockCapacity = 4;

  final List<String> grid;
  final List<String> dock;
  final Map<String, HomeFolder> folders;

  factory HomeIconOrder.resolve(List<AppInfo> apps, HomeIconOrder? saved) {
    final remaining = {for (final app in apps) app.packageName};
    final preferredDock =
        saved?.dock ?? DockApps.select(apps).map((app) => app.packageName);
    final dock =
        preferredDock.where(remaining.remove).take(dockCapacity).toList();
    final folders = <String, HomeFolder>{};
    for (final entry
        in saved?.folders.entries ?? const <MapEntry<String, HomeFolder>>[]) {
      final members = entry.value.apps.where(remaining.remove).toList();
      if (members.isNotEmpty) {
        folders[entry.key] = HomeFolder(entry.value.name, members);
      }
    }
    final visible = {
      settings,
      ...remaining,
      ...folders.keys,
      for (final kind in HomeWidgetKind.values)
        if (saved?.grid.contains(kind.id) ?? false) kind.id,
    };
    return HomeIconOrder(
      grid: [
        for (final id in saved?.grid ?? const [settings])
          if (visible.remove(id)) id,
        ...visible,
      ],
      dock: dock,
      folders: folders,
    );
  }

  bool isApp(String id) =>
      id != settings &&
      !folders.containsKey(id) &&
      HomeWidgetKind.fromId(id) == null;

  HomeIconOrder move(String icon, IconArea area, String? target) {
    if (icon == target || (area == IconArea.dock && !isApp(icon))) {
      return this;
    }
    final nextGrid = grid.toList();
    final nextDock = dock.toList();
    final origin = nextDock.contains(icon) ? nextDock : nextGrid;
    final destination = area == IconArea.grid ? nextGrid : nextDock;
    final from = origin.indexOf(icon);
    final to =
        target == null ? destination.length : destination.indexOf(target);
    if (from < 0 || to < 0) return this;

    if (origin != destination &&
        area == IconArea.dock &&
        nextDock.length == dockCapacity) {
      if (target == null) return this;
      origin[from] = target;
      destination[to] = icon;
    } else {
      origin.removeAt(from);
      destination.insert(to.clamp(0, destination.length), icon);
    }
    return HomeIconOrder(grid: nextGrid, dock: nextDock, folders: folders);
  }

  HomeIconOrder toggleWidget(HomeWidgetKind kind) => HomeIconOrder(
        grid: grid.contains(kind.id)
            ? grid.where((id) => id != kind.id).toList()
            : [kind.id, ...grid],
        dock: dock,
        folders: folders,
      );

  HomeIconOrder createFolder(String id, String name, String firstApp) {
    if (!isApp(firstApp) ||
        (!grid.contains(firstApp) && !dock.contains(firstApp))) {
      return this;
    }
    return HomeIconOrder(
      grid: grid.contains(firstApp)
          ? [for (final item in grid) item == firstApp ? id : item]
          : [...grid, id],
      dock: dock.where((item) => item != firstApp).toList(),
      folders: {
        ...folders,
        id: HomeFolder(name, [firstApp])
      },
    );
  }

  HomeIconOrder addToFolder(String folderId, String app) {
    final folder = folders[folderId];
    if (folder == null ||
        !isApp(app) ||
        (!grid.contains(app) && !dock.contains(app))) {
      return this;
    }
    return HomeIconOrder(
      grid: grid.where((item) => item != app).toList(),
      dock: dock.where((item) => item != app).toList(),
      folders: {
        ...folders,
        folderId: HomeFolder(folder.name, [...folder.apps, app]),
      },
    );
  }

  HomeIconOrder renameFolder(String id, String name) {
    final folder = folders[id];
    if (folder == null) return this;
    return HomeIconOrder(
      grid: grid,
      dock: dock,
      folders: {...folders, id: HomeFolder(name, folder.apps)},
    );
  }

  HomeIconOrder removeFromFolder(String folderId, String app) {
    final folder = folders[folderId];
    if (folder == null || !folder.apps.contains(app)) return this;
    if (folder.apps.length == 1) return dissolveFolder(folderId);
    return HomeIconOrder(
      grid: [
        for (final item in grid) ...[item, if (item == folderId) app],
      ],
      dock: dock,
      folders: {
        ...folders,
        folderId: HomeFolder(
          folder.name,
          folder.apps.where((member) => member != app).toList(),
        ),
      },
    );
  }

  HomeIconOrder dissolveFolder(String id) {
    final folder = folders[id];
    if (folder == null) return this;
    return HomeIconOrder(
      grid: [
        for (final item in grid)
          if (item == id) ...folder.apps else item,
      ],
      dock: dock,
      folders: {...folders}..remove(id),
    );
  }
}

class HomeOrderStore {
  static const _key = 'homeIconOrder';
  static HomeIconOrder? _current;
  static Future<void> _pending = Future.value();
  static HomeIconOrder? get current => _current;

  static void init() {
    _current = null;
    final value = Persist.getString(_key);
    if (value == null || value.isEmpty) return;
    try {
      final data = jsonDecode(value) as Map<String, dynamic>;
      _current = HomeIconOrder(
        grid: (data['grid'] as List).whereType<String>().toList(),
        dock: (data['dock'] as List).whereType<String>().toList(),
        folders: {
          for (final entry
              in (data['folders'] as Map<String, dynamic>? ?? {}).entries)
            entry.key: HomeFolder(
              entry.value['name'] as String,
              (entry.value['apps'] as List).whereType<String>().toList(),
            ),
        },
      );
    } on FormatException {
      _current = null;
    } on TypeError {
      _current = null;
    }
  }

  static Future<bool> save(HomeIconOrder? order) {
    _current = order;
    final encoded = order == null
        ? ''
        : jsonEncode({
            'grid': order.grid,
            'dock': order.dock,
            'folders': {
              for (final entry in order.folders.entries)
                entry.key: {'name': entry.value.name, 'apps': entry.value.apps},
            },
          });
    final write = _pending.then((_) => Persist.setString(_key, encoded));
    _pending = write.then<void>((_) {}, onError: (Object error) {});
    return write;
  }
}
