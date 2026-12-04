import 'package:flutter/material.dart';
import 'home_metrics.dart';

/// Dock de vidro fosco, discreto e sem bordas ou brilhos.
class HomeDock extends StatelessWidget {
  const HomeDock({
    super.key,
    required this.children,
    required this.iconSize,
  });

  final List<Widget> children;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final double radius = iconSize * 0.5;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: HomeMetrics.horizontalPadding,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0x54FFFFFF), Color(0x30FFFFFF)],
          ),
        ),
        child: Row(
          children: [
            for (final child in children) Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
