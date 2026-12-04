import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:installed_apps/installed_apps.dart';

/// Owns the ordered catalog of launchable apps shown by the home screen.
///
/// The catalog is loaded from the native launcher query implemented in
/// `MainActivity.kt`. The native side also renders adaptive icons without
/// the system mask so Flutter can apply its own rounded clipping.
class AppService {
  AppService._();

  /// Must stay in sync with `applicationId` in `android/app/build.gradle`.
  static const String _ownPackageName = 'com.rfx.ilauncher';

  /// Native channel implemented by `android/app/src/main/.../MainActivity.kt`.
  static const MethodChannel _channel =
      MethodChannel('com.rfx.ilauncher/native');

  static final ValueNotifier<List<AppInfo>> _apps =
      ValueNotifier<List<AppInfo>>(const <AppInfo>[]);

  static Future<void>? _pendingRefresh;
  static final _queuedIcons = <int, Map<String, Completer<Uint8List?>>>{};
  static bool _loadingIcons = false;

  /// Immutable, name-sorted snapshot of the catalog.
  static List<AppInfo> get allApps => _apps.value;

  /// Reactive catalog for the home screen.
  static ValueListenable<List<AppInfo>> get apps => _apps;

  /// Loads the catalog once. Kept for the existing startup flow.
  static Future<void> init() => refresh();

  /// Combines icons requested by a frame into small background-channel calls.
  /// Flutter's image cache keeps decoded icons across pages and app resumes.
  static Future<Uint8List?> loadIcon(String packageName, int size) {
    final queue = _queuedIcons.putIfAbsent(size, () => {});
    final request = queue.putIfAbsent(packageName, Completer<Uint8List?>.new);
    if (!_loadingIcons) {
      _loadingIcons = true;
      Timer.run(() => unawaited(_loadQueuedIcons()));
    }
    return request.future;
  }

  static Future<void> _loadQueuedIcons() async {
    while (_queuedIcons.isNotEmpty) {
      final size = _queuedIcons.keys.first;
      final queue = _queuedIcons[size]!;
      final batch = queue.entries.take(8).toList();
      for (final entry in batch) {
        queue.remove(entry.key);
      }
      if (queue.isEmpty) _queuedIcons.remove(size);

      Map<String, Uint8List>? icons;
      try {
        icons = await _channel.invokeMapMethod<String, Uint8List>(
          'getAppIcons',
          {
            'packages': [for (final entry in batch) entry.key],
            'size': size
          },
        );
      } catch (_) {
        // A missing icon can use the same placeholder as an unsupported app.
      }
      for (final entry in batch) {
        entry.value.complete(icons?[entry.key]);
      }
    }
    _loadingIcons = false;
  }

  /// Re-discovers launchable apps (for example after installing or removing
  /// an app, or when the launcher returns to the foreground).
  ///
  /// Concurrent calls share the same in-flight query. A valid empty result is
  /// published as-is (for example, after the last app is removed); platform
  /// errors and invalid payloads keep the last known good catalog.
  static Future<void> refresh() {
    final pending = _pendingRefresh;
    if (pending != null) return pending;

    late final Future<void> future;
    future = _load().whenComplete(() {
      if (identical(_pendingRefresh, future)) {
        _pendingRefresh = null;
      }
    });
    _pendingRefresh = future;
    return future;
  }

  /// Opens the system screen used to choose the default home app.
  ///
  /// Returns `true` only when the Android activity was opened. This never
  /// changes the default launcher programmatically; the choice stays with the
  /// user in the system UI.
  ///
  /// Native contract: channel `com.rfx.ilauncher/native`, method
  /// `openHomeSettings`, no arguments, returns a boolean.
  static Future<bool> openHomeSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openHomeSettings') ?? false;
    } on MissingPluginException catch (error) {
      debugPrint('AppService: openHomeSettings unavailable: $error');
      return false;
    } on PlatformException catch (error) {
      debugPrint(
        'AppService: openHomeSettings failed: ${error.code} ${error.message}',
      );
      return false;
    }
  }

  static Future<void> _load() async {
    try {
      final dynamic result = await _channel.invokeMethod<dynamic>(
        'getLaunchableApps',
      );
      if (result is! List) {
        debugPrint('AppService: invalid app payload: ${result.runtimeType}');
        return;
      }

      // A list (including an empty one) is a valid catalog. Only invalid
      // payloads or platform errors preserve the previous list.
      final catalog = _sanitize(result);
      if (_sameCatalog(catalog, allApps)) return;
      _apps.value = catalog;
    } on MissingPluginException catch (error) {
      debugPrint('AppService: native channel unavailable: $error');
    } on PlatformException catch (error) {
      debugPrint(
        'AppService: unable to load apps: ${error.code} ${error.message}',
      );
    } catch (error) {
      debugPrint('AppService: unable to load apps: $error');
    }
  }

  static List<AppInfo> _sanitize(List<dynamic> raw) {
    if (raw.isEmpty) return const <AppInfo>[];

    final seenPackages = <String>{};
    final catalog = <AppInfo>[];

    for (final dynamic entry in raw) {
      if (entry is! Map) continue;

      final AppInfo app = AppInfo.create(entry);
      final String name = app.name.trim();
      if (name.isEmpty ||
          app.packageName.isEmpty ||
          app.packageName == _ownPackageName ||
          !app.isLaunchableApp ||
          !seenPackages.add(app.packageName)) {
        continue;
      }
      catalog.add(app);
    }

    catalog.sort((a, b) {
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      if (byName != 0) return byName;
      return a.packageName.compareTo(b.packageName);
    });

    return List<AppInfo>.unmodifiable(catalog);
  }

  static bool _sameCatalog(List<AppInfo> next, List<AppInfo> current) {
    if (next.length != current.length) return false;
    for (var i = 0; i < next.length; i++) {
      final a = next[i];
      final b = current[i];
      if (a.packageName != b.packageName ||
          a.name != b.name ||
          a.versionCode != b.versionCode ||
          a.versionName != b.versionName ||
          a.installedTimestamp != b.installedTimestamp ||
          a.category != b.category ||
          a.isSystemApp != b.isSystemApp) {
        return false;
      }
    }
    return true;
  }
}
