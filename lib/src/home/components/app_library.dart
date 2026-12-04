import 'package:flutter/cupertino.dart';
import 'package:installed_apps/installed_apps.dart';

import 'app_collection.dart';
import 'app_icon_tile.dart';

class AppLibrary extends StatelessWidget {
  const AppLibrary({
    super.key,
    required this.apps,
    required this.onSearch,
    required this.onOpen,
  });

  final List<AppInfo> apps;
  final VoidCallback onSearch;
  final ValueChanged<AppInfo> onOpen;

  static String _group(AppInfo app) => switch (app.category) {
        AppCategory.game => 'Jogos',
        AppCategory.audio || AppCategory.video => 'Entretenimento',
        AppCategory.image => 'Fotos e design',
        AppCategory.social => 'Social',
        AppCategory.news => 'Notícias',
        AppCategory.maps => 'Navegação',
        AppCategory.productivity => 'Produtividade',
        AppCategory.accessibility => 'Acessibilidade',
        AppCategory.undefined => app.isSystemApp ? 'Sistema' : 'Outros',
      };

  Future<void> _openGroup(
    BuildContext context,
    String title,
    List<AppInfo> group,
  ) async {
    final selection =
        await showAppCollection(context, title: title, apps: group);
    if (context.mounted && selection != null) onOpen(selection.app);
  }

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<AppInfo>>{};
    for (final app in apps) {
      groups.putIfAbsent(_group(app), () => []).add(app);
    }
    final titles = groups.keys.where((title) => title != 'Outros').toList()
      ..sort();
    if (groups.containsKey('Outros')) titles.add('Outros');

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: const Color(0xD4252333),
      ),
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          const Text(
            'Biblioteca de Apps',
            style: TextStyle(
              fontSize: 25,
              color: CupertinoColors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          CupertinoButton(
            alignment: Alignment.centerLeft,
            color: const Color(0x33FFFFFF),
            foregroundColor: CupertinoColors.white,
            borderRadius: BorderRadius.circular(14),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            onPressed: onSearch,
            child: const Text('Buscar todos os apps'),
          ),
          const SizedBox(height: 14),
          if (titles.isEmpty)
            const Text(
              'Os apps instalados aparecerão aqui.',
              style: TextStyle(color: CupertinoColors.white),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) => Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final title in titles)
                    SizedBox(
                      width: constraints.maxWidth >= 270
                          ? (constraints.maxWidth - 10) / 2
                          : constraints.maxWidth,
                      child: CupertinoButton(
                        alignment: Alignment.centerLeft,
                        color: const Color(0x29FFFFFF),
                        foregroundColor: CupertinoColors.white,
                        borderRadius: BorderRadius.circular(17),
                        padding: const EdgeInsets.all(12),
                        onPressed: () =>
                            _openGroup(context, title, groups[title]!),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 5),
                            Text(
                              groups[title]!.length == 1
                                  ? '1 app'
                                  : '${groups[title]!.length} apps',
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xD0FFFFFF)),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 30,
                              child: Row(
                                children: [
                                  for (final app in groups[title]!.take(4))
                                    Flexible(
                                      child: Padding(
                                        padding:
                                            const EdgeInsets.only(right: 3),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: AppIconTile(
                                              size: 27,
                                              icon: app.icon,
                                              name: app.name),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
