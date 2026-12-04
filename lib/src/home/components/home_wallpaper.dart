import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Fundo da home: wallpaper atual + scrim discreto para manter status bar,
/// rótulos e dock legíveis sobre imagens claras.
class HomeWallpaper extends StatelessWidget {
  const HomeWallpaper({
    super.key,
    required this.wallpaper,
    required this.child,
  });

  final ValueListenable<ImageProvider<Object>> wallpaper;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ImageProvider<Object>>(
      valueListenable: wallpaper,
      builder: (context, image, _) {
        return Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFF101014)),
            Image(
              image: image,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
              errorBuilder: (context, error, stackTrace) => const ColoredBox(
                color: Color(0xFF1C1C1E),
              ),
            ),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, 0.18, 0.72, 1],
                    colors: [
                      Color(0x59000000),
                      Color(0x00000000),
                      Color(0x00000000),
                      Color(0x40000000),
                    ],
                  ),
                ),
              ),
            ),
            child,
          ],
        );
      },
    );
  }
}
