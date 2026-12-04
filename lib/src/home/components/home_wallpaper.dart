import 'dart:math' as math;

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
    final viewport = MediaQuery.sizeOf(context);
    final decodeSize = (math.max(viewport.width, viewport.height) *
            MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(1, 2400);
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: ValueListenableBuilder<ImageProvider<Object>>(
            valueListenable: wallpaper,
            builder: (context, image, _) => ColoredBox(
              color: const Color(0xFF101014),
              child: Image(
                image: ResizeImage(
                  image,
                  width: decodeSize,
                  height: decodeSize,
                  policy: ResizeImagePolicy.fit,
                ),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                filterQuality: FilterQuality.low,
                errorBuilder: (_, __, ___) => const SizedBox.expand(),
              ),
            ),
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
  }
}
