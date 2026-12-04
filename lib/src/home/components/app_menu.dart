import 'package:flutter/material.dart';
import 'package:installed_apps/installed_apps.dart';

import 'app_icon_tile.dart';
import 'home_app_button.dart';

/// Aplicativo exibido no dock (ícone sem rótulo).
class AppMenu extends StatelessWidget {
  const AppMenu({
    super.key,
    required this.app,
    required this.iconSize,
    required this.onTap,
    this.onLongPress,
    this.showLabel = false,
  });

  final AppInfo app;
  final double iconSize;
  final bool showLabel;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return HomeAppButton(
      semanticLabel: app.name,
      label: showLabel ? app.name : null,
      onTap: onTap,
      onLongPress: onLongPress,
      icon: AppIconTile(
        size: iconSize,
        icon: app.icon,
        name: app.name,
      ),
    );
  }
}
