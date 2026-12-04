import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:installed_apps/app_info.dart';

import 'app_menu.dart';
import 'home_metrics.dart';

/// Dock de vidro fosco, discreto e sem bordas ou brilhos.
class HomeDock extends StatelessWidget {
  const HomeDock({
    super.key,
    required this.apps,
    required this.iconSize,
  });

  final List<AppInfo> apps;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final double radius = iconSize * 0.5;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: HomeMetrics.horizontalPadding,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            color: const Color(0x29FFFFFF),
            child: Row(
              children: [
                for (final app in apps)
                  Expanded(
                    child: Center(
                      child: AppMenu(app: app, iconSize: iconSize),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
