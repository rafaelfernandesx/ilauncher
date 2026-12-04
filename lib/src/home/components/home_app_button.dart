import 'package:flutter/material.dart';

/// Item tocável usado tanto na grade quanto no dock.
class HomeAppButton extends StatelessWidget {
  const HomeAppButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.label,
    this.onLongPress,
    this.semanticLabel,
  });

  final Widget icon;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String? label;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final String? text = label;

    return Semantics(
      button: true,
      label: semanticLabel ?? text,
      excludeSemantics: true,
      onTap: onTap,
      onLongPress: onLongPress,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            if (text != null) ...[
              const SizedBox(height: 5),
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    height: 1.15,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.05,
                    shadows: [
                      Shadow(
                        color: Color(0xCC000000),
                        offset: Offset(0, 1),
                        blurRadius: 4,
                      ),
                      Shadow(
                        color: Color(0x66000000),
                        blurRadius: 7,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
