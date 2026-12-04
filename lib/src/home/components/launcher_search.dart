import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:installed_apps/installed_apps.dart';

import '../../core/settings/settings.dart';
import '../../settings/settings_routes.dart';
import 'app_icon_tile.dart';

Future<void> showLauncherSearch(
  BuildContext context, {
  required List<AppInfo> apps,
}) async {
  final selection = await Navigator.of(context).push<_SearchEntry>(
    PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 150),
      reverseTransitionDuration: const Duration(milliseconds: 140),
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
    final query = _normalize(_query).trim();
    final terms = query.split(_whitespace);
    final results = query.isEmpty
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
            const _SearchBackground(),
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
                            child: CustomScrollView(
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              slivers: [
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        20, 12, 20, 6),
                                    child: Text(
                                      query.isEmpty
                                          ? 'Sugestões'
                                          : 'Aplicativos',
                                      style: const TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ),
                                SliverPadding(
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 0, 20, 12),
                                  sliver: SliverList.builder(
                                    itemCount: results.length,
                                    itemBuilder: (context, index) {
                                      final entry = results[index];
                                      return DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: const Color(0xB535343F),
                                          borderRadius: BorderRadius.vertical(
                                            top: Radius.circular(
                                                index == 0 ? 16 : 0),
                                            bottom: Radius.circular(
                                                index == results.length - 1
                                                    ? 16
                                                    : 0),
                                          ),
                                        ),
                                        child: CupertinoListTile(
                                          key: ValueKey(
                                              entry.app?.packageName ??
                                                  'settings'),
                                          leadingSize: 35,
                                          leading: AppIconTile(
                                            size: 34,
                                            app: entry.app,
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
                                      );
                                    },
                                  ),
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

class _SearchBackground extends StatelessWidget {
  const _SearchBackground();

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: ValueListenableBuilder<ImageProvider<Object>>(
          valueListenable: Settings.wallpaper,
          builder: (context, image, _) => Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xFF262530)),
              // A tiny wallpaper thumbnail gives Spotlight a soft backdrop
              // without sampling and blurring the entire screen on every frame.
              Image(
                image: ResizeImage(
                  image,
                  width: 36,
                  height: 48,
                  policy: ResizeImagePolicy.fit,
                ),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.low,
                errorBuilder: (_, __, ___) => const SizedBox.expand(),
              ),
              const ColoredBox(color: Color(0xB8262530)),
            ],
          ),
        ),
      );
}

class _SearchEntry {
  _SearchEntry([this.app]);

  final AppInfo? app;
  String get label => app?.name ?? 'Ajustes';
  late final String keywords = _normalize(
    '$label ${app?.packageName ?? 'configurações iLauncher'}',
  );
}

const _accentGroups = {
  'a': 'àáâãäå',
  'c': 'ç',
  'e': 'èéêë',
  'i': 'ìíîï',
  'n': 'ñ',
  'o': 'òóôõö',
  'u': 'ùúûü',
  'y': 'ýÿ',
};
final _whitespace = RegExp(r'\s+');
final _accentMap = {
  for (final group in _accentGroups.entries)
    for (final letter in group.value.split('')) letter: group.key,
};
final _accents = RegExp('[${_accentMap.keys.join()}\u0300-\u036f]');

String _normalize(String text) => text
    .toLowerCase()
    .replaceAllMapped(_accents, (match) => _accentMap[match[0]] ?? '');
