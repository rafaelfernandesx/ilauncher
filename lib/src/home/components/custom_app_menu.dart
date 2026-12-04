import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'app_icon_tile.dart';
import 'home_app_button.dart';

/// Atalho interno do launcher (por enquanto, Ajustes).
class CustomAppMenu extends StatelessWidget {
  const CustomAppMenu({
    super.key,
    required this.iconSize,
    required this.label,
    required this.onTap,
    this.onLongPress,
    this.svgPath = 'assets/icons/svg/settings-icon.svg',
  });

  final double iconSize;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String svgPath;

  @override
  Widget build(BuildContext context) {
    return HomeAppButton(
      semanticLabel: label,
      label: label,
      onTap: onTap,
      onLongPress: onLongPress,
      icon: AppIconTile(
        size: iconSize,
        child: SvgPicture.asset(
          svgPath,
          width: iconSize,
          height: iconSize,
          fit: BoxFit.cover,
          semanticsLabel: label,
        ),
      ),
    );
  }
}
