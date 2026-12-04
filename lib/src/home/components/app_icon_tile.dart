import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Ícone de aplicativo no formato arredondado do iOS.
///
/// O fundo branco evita que ícones com transparência fiquem ilegíveis sobre o
/// wallpaper. Quando os bytes do ícone não estão disponíveis, desenha uma
/// inicial colorida como fallback.
class AppIconTile extends StatelessWidget {
  const AppIconTile({
    super.key,
    required this.size,
    this.icon,
    this.name = '',
    this.child,
  }) : assert(
          child == null || icon == null,
          'Informe bytes do ícone ou um filho, não os dois.',
        );

  final double size;
  final Uint8List? icon;
  final String name;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final BorderRadius borderRadius = BorderRadius.circular(size * 0.225);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: size * 0.14,
            offset: Offset(0, size * 0.04),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: icon != null
            ? Image.memory(
                icon!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                errorBuilder: (context, error, stackTrace) => _fallback(),
              )
            : child ?? _fallback(),
      ),
    );
  }

  Widget _fallback() {
    final String trimmed = name.trim();
    final String initial =
        trimmed.isEmpty ? '?' : trimmed.substring(0, 1).toUpperCase();
    final int seed = trimmed.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
    const List<Color> palette = <Color>[
      Color(0xFF5B8DEF),
      Color(0xFF8E6CEF),
      Color(0xFFEF6C8E),
      Color(0xFFEF9F4B),
      Color(0xFF32A875),
      Color(0xFF3AA6B9),
    ];

    return ColoredBox(
      color: palette[seed % palette.length],
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.4,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
