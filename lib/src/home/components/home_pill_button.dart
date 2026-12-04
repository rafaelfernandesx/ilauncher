import 'dart:ui';

import 'package:flutter/cupertino.dart';

class HomePillButton extends StatelessWidget {
  const HomePillButton({
    super.key,
    required this.onPressed,
    required this.height,
    required this.label,
    required this.icon,
  });

  final VoidCallback onPressed;
  final double height;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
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
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    color: const Color(0xE6FFFFFF),
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: const TextStyle(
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
