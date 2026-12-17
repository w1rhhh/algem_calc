import "fraction.dart";
import "latex_utils.dart";
import "solution.dart";

({List<List<Fraction>> grid, int swaps, int rank, List<Step> leaves})
gaussForward(List<List<Fraction>> source, {bool recordSteps = false}) {
  final grid = source.map((row) => List<Fraction>.from(row)).toList();
  final rows = grid.length;
  final cols = grid.first.length;
  final leaves = <Step>[
    if (recordSteps) Leaf("Исходная матрица", latex: gridToLatex(grid)),
  ];

  int pivotRow = 0;
  int swaps = 0;

  for (var col = 0; col < cols && pivotRow < rows; ++col) {
    int? foundRow;
    for (var r = pivotRow; r < rows; ++r) {
      if (!grid[r][col].isZero) {
        foundRow = r;
        break;
      }
    }

    if (foundRow == null) continue;

    if (foundRow != pivotRow) {
      final temp = grid[pivotRow];
      grid[pivotRow] = grid[foundRow];
      grid[foundRow] = temp;
      swaps++;

      if (recordSteps) {
        leaves.add(
          Leaf(
            "Меняем местами строки ${pivotRow + 1} и ${foundRow + 1}",
            latex:
                "R_{${pivotRow + 1}} \\leftrightarrow R_{${foundRow + 1}} \\Rightarrow ${gridToLatex(grid)}",
          ),
        );
      }
    }

    final pivot = grid[pivotRow][col];

    for (var r = pivotRow + 1; r < rows; ++r) {
      if (grid[r][col].isZero) continue;

      final factor = grid[r][col] / pivot;
      grid[r][col] = Fraction(0);

      for (var c = col + 1; c < cols; ++c) {
        grid[r][c] -= factor * grid[pivotRow][c];
      }

      if (recordSteps) {
        leaves.add(
          Leaf(
            "Обнуляем элемент [${r + 1}, ${col + 1}]",
            latex:
                "${rowOpLatex(r, pivotRow, factor)} \\Rightarrow ${gridToLatex(grid)}",
          ),
        );
      }
    }

    pivotRow++;
  }

  return (grid: grid, swaps: swaps, rank: pivotRow, leaves: leaves);
}

({
  List<List<Fraction>> grid,
  List<int> pivotCols,
  Map<int, int> colToRow,
  List<Step> leaves,
})
gaussJordan(
  List<List<Fraction>> source, {
  int? maxCols,
  int? splitCol,
  bool recordSteps = false,
  String? initText,
}) {
  final grid = source.map((row) => List<Fraction>.from(row)).toList();
  final rows = grid.length;
  final cols = grid.first.length;
  final limitCol = maxCols ?? cols;

  final leaves = <Step>[
    if (recordSteps)
      Leaf(
        initText ?? "Исходная матрица",
        latex: gridToLatex(grid, splitCol: splitCol),
      ),
  ];

  final pivotCols = <int>[];
  final colToRow = <int, int>{};
  int pivotRow = 0;

  for (var col = 0; col < limitCol && pivotRow < rows; ++col) {
    int? foundRow;
    for (var r = pivotRow; r < rows; ++r) {
      if (!grid[r][col].isZero) {
        foundRow = r;
        break;
      }
    }

    if (foundRow == null) continue;

    if (foundRow != pivotRow) {
      final temp = grid[pivotRow];
      grid[pivotRow] = grid[foundRow];
      grid[foundRow] = temp;

      if (recordSteps) {
        leaves.add(
          Leaf(
            "Меняем местами строки ${pivotRow + 1} и ${foundRow + 1}",
            latex:
                "R_{${pivotRow + 1}} \\leftrightarrow R_{${foundRow + 1}} \\Rightarrow ${gridToLatex(grid, splitCol: splitCol)}",
          ),
        );
      }
    }

    final pivot = grid[pivotRow][col];
    if (!pivot.isOne) {
      for (var c = col; c < cols; ++c) {
        grid[pivotRow][c] = grid[pivotRow][c] / pivot;
      }

      if (recordSteps) {
        leaves.add(
          Leaf(
            "Нормируем строку ${pivotRow + 1}",
            latex:
                "R_{${pivotRow + 1}} \\leftarrow R_{${pivotRow + 1}} \\div ${wrapLatex(pivot)} \\Rightarrow ${gridToLatex(grid, splitCol: splitCol)}",
          ),
        );
      }
    }

    for (var r = 0; r < rows; ++r) {
      if (r == pivotRow || grid[r][col].isZero) continue;

      final factor = grid[r][col];
      grid[r][col] = Fraction(0);

      for (var c = col + 1; c < cols; ++c) {
        grid[r][c] -= factor * grid[pivotRow][c];
      }

      if (recordSteps) {
        leaves.add(
          Leaf(
            "Обнуляем элемент [${r + 1}, ${col + 1}]",
            latex:
                "${rowOpLatex(r, pivotRow, factor)} \\Rightarrow ${gridToLatex(grid, splitCol: splitCol)}",
          ),
        );
      }
    }

    pivotCols.add(col);
    colToRow[col] = pivotRow;
    pivotRow++;
  }

  return (grid: grid, pivotCols: pivotCols, colToRow: colToRow, leaves: leaves);
}
