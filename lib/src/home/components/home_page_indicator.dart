import 'package:flutter/material.dart';

/// Indicador de páginas da grade, no estilo clássico do iOS.
class HomePageIndicator extends StatelessWidget {
  const HomePageIndicator({
    super.key,
    required this.count,
    required this.current,
    this.onSelected,
  });

  final int count;
  final int current;
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Página ${current + 1} de $count',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count, (index) {
          final bool active = index == current;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onSelected == null ? null : () => onSelected!(index),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active
                      ? const Color(0xF2FFFFFF)
                      : const Color(0x59FFFFFF),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
