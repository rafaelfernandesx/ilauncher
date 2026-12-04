import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../home_icon_order.dart';
import 'home_metrics.dart';

class HomeGridCell {
  const HomeGridCell(this.id, this.column, this.row, this.width, this.height);

  final String? id;
  final int column;
  final int row;
  final int width;
  final int height;
}

/// Packs icons and widgets in reading order. A widget never straddles two pages.
List<List<HomeGridCell>> layoutHomePages(
  List<String> ids,
  HomeGridMetrics metrics, {
  required bool showEmptySlots,
}) {
  const columns = HomeMetrics.columns;
  final pages = <List<HomeGridCell>>[];
  var cells = <HomeGridCell>[];
  var occupied = List.filled(metrics.slots, false);
  var cursor = 0;

  void nextPage() {
    pages.add(cells);
    cells = [];
    occupied = List.filled(metrics.slots, false);
    cursor = 0;
  }

  for (final id in ids) {
    final isWidget = HomeWidgetKind.fromId(id) != null;
    final width = isWidget ? 2 : 1;
    final height = isWidget ? math.min(2, metrics.rows) : 1;
    while (true) {
      if (cursor == metrics.slots) nextPage();
      final column = cursor % columns;
      final row = cursor ~/ columns;
      cursor++;
      if (column + width > columns || row + height > metrics.rows) continue;
      final footprint = [
        for (var y = row; y < row + height; y++)
          for (var x = column; x < column + width; x++) y * columns + x,
      ];
      if (footprint.any((index) => occupied[index])) continue;
      for (final index in footprint) {
        occupied[index] = true;
      }
      cells.add(HomeGridCell(id, column, row, width, height));
      break;
    }
  }

  if (showEmptySlots) {
    for (var index = 0; index < occupied.length; index++) {
      if (!occupied[index]) {
        cells.add(HomeGridCell(null, index % columns, index ~/ columns, 1, 1));
      }
    }
  }
  nextPage();
  return pages;
}

class HomeGridPage extends StatelessWidget {
  const HomeGridPage({
    super.key,
    required this.cells,
    required this.rows,
    required this.tileBuilder,
  });

  final List<HomeGridCell> cells;
  final int rows;
  final Widget Function(String? id) tileBuilder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / HomeMetrics.columns;
          final slotHeight = constraints.maxHeight / rows;
          return Stack(
            fit: StackFit.expand,
            children: [
              for (final cell in cells)
                Positioned(
                  key: ValueKey((cell.id, cell.column, cell.row)),
                  left: slotWidth * cell.column,
                  top: slotHeight * cell.row,
                  width: slotWidth * cell.width,
                  height: slotHeight * cell.height,
                  child: tileBuilder(cell.id),
                ),
            ],
          );
        },
      );
}
