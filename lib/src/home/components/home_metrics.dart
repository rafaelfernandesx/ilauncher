import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Medidas compartilhadas pela grade, pelo dock e pela busca.
///
/// A grade mantém quatro colunas fixas e adapta apenas a quantidade de linhas
/// (até seis) e o tamanho dos ícones ao espaço disponível. Assim a home não
/// estoura em telas pequenas nem em paisagem.
abstract final class HomeMetrics {
  static const int columns = 4;
  static const int maxRows = 6;

  /// Mesma margem lateral para a grade e para o dock.
  static const double horizontalPadding = 12;

  static const double maxIconSize = 60;
  static const double minIconSize = 24;

  /// Altura reservada para o rótulo + respiro entre ícone e rótulo.
  static const double labelBlock = 22;

  /// Altura mínima de uma linha para ainda caber ícone e rótulo legíveis.
  static const double minRowHeight = 62;

  /// Área reservada para os indicadores de página no rodapé da grade.
  static const double pageIndicatorHeight = 18;

  /// Ícone do dock acompanha a largura das colunas da grade.
  static double dockIconSize(double width) {
    final double available = math.max(0, width - horizontalPadding * 2);
    final double cellWidth = available / columns;
    return (cellWidth * 0.7).clamp(40.0, maxIconSize);
  }

  static HomeGridMetrics gridMetrics(Size size) {
    final double width = math.max(0, size.width);
    final double gridHeight = math.max(0, size.height - pageIndicatorHeight);

    final double cellWidth = width / columns;
    final double widthLimitedIcon =
        (cellWidth * 0.7).clamp(minIconSize, maxIconSize);

    final int rows = (gridHeight / minRowHeight).floor().clamp(1, maxRows);
    final double rowHeight = gridHeight / rows;
    final double iconSize =
        math.min(widthLimitedIcon, rowHeight - labelBlock).clamp(
              minIconSize,
              maxIconSize,
            );

    return HomeGridMetrics(rows: rows, iconSize: iconSize);
  }
}

class HomeGridMetrics {
  const HomeGridMetrics({required this.rows, required this.iconSize});

  final int rows;
  final double iconSize;

  int get slots => rows * HomeMetrics.columns;
}
