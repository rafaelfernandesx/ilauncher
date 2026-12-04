import 'package:flutter/cupertino.dart';
import 'package:installed_apps/app_info.dart';

import 'app_icon_tile.dart';
import 'home_app_button.dart';

Future<({AppInfo app, bool remove})?> showAppCollection(
  BuildContext context, {
  required String title,
  required List<AppInfo> apps,
  bool grid = false,
  bool removable = false,
}) =>
    showCupertinoModalPopup<({AppInfo app, bool remove})>(
      context: context,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 460,
            maxHeight: MediaQuery.sizeOf(context).height * 0.7,
          ),
          child: Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.secondarySystemGroupedBackground,
                context,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 21,
                          )),
                    ),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Fechar'),
                    ),
                  ],
                ),
                Flexible(
                  child: grid
                      ? GridView.builder(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisExtent: 84,
                          ),
                          itemCount: apps.length,
                          itemBuilder: (context, index) {
                            final app = apps[index];
                            return CupertinoButton(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 5),
                              onPressed: () => Navigator.pop(
                                  context, (app: app, remove: false)),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AppIconTile(
                                      size: 47, icon: app.icon, name: app.name),
                                  const SizedBox(height: 5),
                                  Text(
                                    app.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: CupertinoColors.label
                                          .resolveFrom(context),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          itemCount: apps.length,
                          itemBuilder: (context, index) {
                            final app = apps[index];
                            return CupertinoListTile(
                              leadingSize: 38,
                              leading: AppIconTile(
                                  size: 38, icon: app.icon, name: app.name),
                              title: Text(app.name),
                              onTap: () => Navigator.pop(
                                  context, (app: app, remove: false)),
                              trailing: removable
                                  ? CupertinoButton(
                                      padding: EdgeInsets.zero,
                                      onPressed: () => Navigator.pop(
                                          context, (app: app, remove: true)),
                                      child: Semantics(
                                        label: 'Retirar ${app.name} da pasta',
                                        child: const Icon(
                                            CupertinoIcons.minus_circle,
                                            size: 22),
                                      ),
                                    )
                                  : const CupertinoListTileChevron(),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

class HomeFolderTile extends StatelessWidget {
  const HomeFolderTile({
    super.key,
    required this.name,
    required this.apps,
    required this.size,
    required this.onTap,
    this.onLongPress,
  });

  final String name;
  final List<AppInfo> apps;
  final double size;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final iconSize = size * 0.22;
    return HomeAppButton(
      label: name,
      semanticLabel: 'Pasta $name',
      onTap: onTap,
      onLongPress: onLongPress,
      icon: Container(
        width: size,
        height: size,
        alignment: Alignment.topLeft,
        padding: EdgeInsets.all(size * 0.1),
        decoration: BoxDecoration(
          color: const Color(0x75FFFFFF),
          borderRadius: BorderRadius.circular(size * 0.225),
        ),
        child: Wrap(
          spacing: size * 0.067,
          runSpacing: size * 0.067,
          children: [
            for (final app in apps.take(9))
              AppIconTile(size: iconSize, icon: app.icon, name: app.name),
          ],
        ),
      ),
    );
  }
}
