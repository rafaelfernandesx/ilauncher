import 'package:flutter/widgets.dart';

/// A home avança com um gesto curto sem exigir meia tela de deslocamento.
class HomePagePhysics extends ScrollPhysics {
  const HomePagePhysics({required this.dragOrigin, super.parent});

  final int? Function() dragOrigin;

  @override
  HomePagePhysics applyTo(ScrollPhysics? ancestor) =>
      HomePagePhysics(dragOrigin: dragOrigin, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange || position.viewportDimension <= 0) {
      return super.createBallisticSimulation(position, velocity);
    }
    final width = position.viewportDimension;
    final page = (position.pixels - position.minScrollExtent) / width;
    final origin = dragOrigin();
    var targetPage = page.round();
    if (origin != null) {
      final displacement = page - origin;
      targetPage = origin;
      if (velocity.abs() >= 300) {
        targetPage += velocity.sign.toInt();
      } else if (displacement.abs() >= 0.18) {
        targetPage += displacement.sign.toInt();
      }
    }

    final target = (position.minScrollExtent + width * targetPage)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    final tolerance = toleranceFor(position);
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}
