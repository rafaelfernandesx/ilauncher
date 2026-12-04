import 'dart:ui';

import 'package:flutter/cupertino.dart';

/// Botão "Buscar" no estilo da home do iOS 17.
class HomeSearchButton extends StatelessWidget {
  const HomeSearchButton({
    super.key,
    required this.onPressed,
    required this.height,
  });

  final VoidCallback onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Buscar aplicativos',
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        pressedOpacity: 0.55,
        onPressed: onPressed,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: height,
              padding: EdgeInsets.symmetric(horizontal: height * 0.48),
              color: const Color(0x4D000000),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    CupertinoIcons.search,
                    color: Color(0xE6FFFFFF),
                    size: 14,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Buscar',
                    style: TextStyle(
                      color: Color(0xF2FFFFFF),
                      fontSize: 13,
                      height: 1,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
