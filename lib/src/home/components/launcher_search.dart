import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:installed_apps/installed_apps.dart';

import '../../settings/settings_routes.dart';
import 'app_icon_tile.dart';

Future<void> showLauncherSearch(
  BuildContext context, {
  required List<AppInfo> apps,
}) async {
  final selection = await Navigator.of(context).push<_SearchEntry>(
    PageRouteBuilder(
      opaque: false,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (_, __, ___) => _LauncherSearch(apps: apps),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
  if (selection == null || !context.mounted) return;

  final app = selection.app;
  if (app == null) {
    SettingsRoutes.pushSettings();
  } else if (await InstalledApps.startApp(app.packageName) != true) {
    InstalledApps.toast('Não foi possível abrir ${app.name}.', true);
  }
}

class _LauncherSearch extends StatefulWidget {
  const _LauncherSearch({required this.apps});

  final List<AppInfo> apps;

  @override
  State<_LauncherSearch> createState() => _LauncherSearchState();
}

class _LauncherSearchState extends State<_LauncherSearch> {
  late final List<_SearchEntry> _entries = [
    _SearchEntry(),
    for (final app in widget.apps) _SearchEntry(app),
  ];
  String _query = '';

  void _select(_SearchEntry entry) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(entry);
  }

  @override
  Widget build(BuildContext context) {
    final terms = _normalize(_query).trim().split(RegExp(r'\s+'));
    final results = _query.trim().isEmpty
        ? _entries.take(8).toList()
        : _entries
            .where((entry) => terms.every(entry.keywords.contains))
            .toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CupertinoTheme(
        data: const CupertinoThemeData(brightness: Brightness.dark),
        child: Stack(
          fit: StackFit.expand,
          children: [
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: const ColoredBox(color: Color(0xB8262530)),
            ),
            CupertinoPageScaffold(
              backgroundColor: CupertinoColors.transparent,
              child: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: CupertinoSearchTextField(
                                  autofocus: true,
                                  autocorrect: false,
                                  placeholder: 'Buscar apps',
                                  backgroundColor: const Color(0x35FFFFFF),
                                  borderRadius: BorderRadius.circular(13),
                                  style:
                                      const TextStyle(color: Color(0xFFFFFFFF)),
                                  placeholderStyle: const TextStyle(
                                    color: Color(0xCFFFFFFF),
                                    fontSize: 16,
                                  ),
                                  itemColor: const Color(0xCFFFFFFF),
                                  onChanged: (query) =>
                                      setState(() => _query = query),
                                  onSubmitted: (_) {
                                    if (results.length == 1) {
                                      _select(results.single);
                                    }
                                  },
                                ),
                              ),
                              CupertinoButton(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                foregroundColor: CupertinoColors.white,
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text('Cancelar'),
                              ),
                            ],
                          ),
                        ),
                        if (results.isEmpty)
                          const Expanded(
                            child: Center(
                              child: Text(
                                'Nenhum aplicativo encontrado',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Color(0xFFEBEBF0)),
                              ),
                            ),
                          )
                        else
                          Expanded(
                            child: ListView(
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: const EdgeInsets.only(bottom: 12),
                              children: [
                                CupertinoListSection.insetGrouped(
                                  header: Text(
                                    _query.trim().isEmpty
                                        ? 'Sugestões'
                                        : 'Aplicativos',
                                  ),
                                  backgroundColor: CupertinoColors.transparent,
                                  decoration: BoxDecoration(
                                    color: const Color(0xB535343F),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  children: [
                                    for (final entry in results)
                                      CupertinoListTile(
                                        leadingSize: 35,
                                        leading: AppIconTile(
                                          size: 34,
                                          icon: entry.app?.icon,
                                          name: entry.label,
                                          child: entry.app == null
                                              ? const ColoredBox(
                                                  color: Color(0xFF85858D),
                                                  child: Icon(
                                                    CupertinoIcons.gear_solid,
                                                    color:
                                                        CupertinoColors.white,
                                                    size: 22,
                                                  ),
                                                )
                                              : null,
                                        ),
                                        title: Text(entry.label),
                                        trailing:
                                            const CupertinoListTileChevron(),
                                        onTap: () => _select(entry),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchEntry {
  _SearchEntry([this.app]);

  final AppInfo? app;
  String get label => app?.name ?? 'Ajustes';
  late final String keywords = _normalize(
    '$label ${app?.packageName ?? 'configurações iLauncher'}',
  );
}

String _normalize(String text) {
  const accentGroups = {
    'a': 'àáâãäå',
    'c': 'ç',
    'e': 'èéêë',
    'i': 'ìíîï',
    'n': 'ñ',
    'o': 'òóôõö',
    'u': 'ùúûü',
    'y': 'ýÿ',
  };
  var normalized =
      text.toLowerCase().replaceAll(RegExp(r'[\u0300-\u036f]'), '');
  for (final group in accentGroups.entries) {
    normalized = normalized.replaceAll(RegExp('[${group.value}]'), group.key);
  }
  return normalized;
}
