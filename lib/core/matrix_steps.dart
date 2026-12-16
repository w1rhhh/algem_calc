import "fraction.dart";
import "matrix.dart";
import "solution.dart";
import "exception.dart";

String _wrap(Fraction f) =>
    f < Fraction(0) ? "\\left(${f.toLatex()}\\right)" : f.toLatex();

String _gridToLatex(List<List<String>> grid, {String env = "pmatrix"}) {
  final body = grid.map((row) => row.join(" & ")).join(" \\\\ ");
  return "\\begin{$env} $body \\end{$env}";
}

Solution<Matrix> add(Matrix a, Matrix b, {bool isSubtract = false}) {
  final answer = isSubtract ? (a - b) : (a + b);
  final sign = isSubtract ? "-" : "+";
  final head = isSubtract ? "Вычитание матриц" : "Сложение матриц";

  final leaves = <Step>[];
  final midGrid = <List<String>>[];

  for (var r = 0; r < a.rows; ++r) {
    final midRow = <String>[];
    for (var c = 0; c < a.cols; ++c) {
      final expr = "${a[r][c].toLatex()} $sign ${_wrap(b[r][c])}";
      midRow.add(expr);
      leaves.add(
        Leaf(
          "Элемент [${r + 1}, ${c + 1}]",
          latex: "$expr = ${answer[r][c].toLatex()}",
        ),
      );
    }
    midGrid.add(midRow);
  }

  final fullLatex =
      "${a.toLatex()} $sign ${b.toLatex()} = ${_gridToLatex(midGrid)} = ${answer.toLatex()}";

  return Solution(answer, head, latex: fullLatex, leaves: leaves);
}

Solution<Matrix> sub(Matrix a, Matrix b) => add(a, b, isSubtract: true);

Solution<Matrix> scale(Matrix a, Object scalar) {
  final k = toFraction(scalar);
  final answer = a * k;

  final leaves = <Step>[];
  final midGrid = <List<String>>[];

  for (var r = 0; r < a.rows; ++r) {
    final midRow = <String>[];
    for (var c = 0; c < a.cols; ++c) {
      final expr = "${_wrap(k)} \\cdot ${_wrap(a[r][c])}";
      midRow.add(expr);
      leaves.add(
        Leaf(
          "Элемент [${r + 1}, ${c + 1}]",
          latex: "$expr = ${answer[r][c].toLatex()}",
        ),
      );
    }
    midGrid.add(midRow);
  }

  final fullLatex =
      "${_wrap(k)} \\cdot ${a.toLatex()} = ${_gridToLatex(midGrid)} = ${answer.toLatex()}";

  return Solution(
    answer,
    "Умножение матрицы на скаляр",
    latex: fullLatex,
    leaves: leaves,
  );
}

Solution<Matrix> transpose(Matrix a) {
  final answer = a.transpose();

  final leaves = <Step>[
    const Leaf(
      "Меняем строки и столбцы местами: элемент a[i, j] переходит в a[j, i]",
    ),
  ];

  final fullLatex = "${a.toLatex()}^{T} = ${answer.toLatex()}";

  return Solution(
    answer,
    "Транспонирование матрицы",
    latex: fullLatex,
    leaves: leaves,
  );
}

Solution<Matrix> multiply(Matrix a, Matrix b) {
  final answer = a * b;

  final leaves = <Step>[];
  final midGrid = <List<String>>[];

  for (var r = 0; r < a.rows; ++r) {
    final midRow = <String>[];
    for (var c = 0; c < b.cols; ++c) {
      final terms = <String>[];
      final prods = <String>[];

      for (var k = 0; k < a.cols; ++k) {
        terms.add("${_wrap(a[r][k])} \\cdot ${_wrap(b[k][c])}");
        prods.add(_wrap(a[r][k] * b[k][c]));
      }

      final expr = terms.join(" + ");
      midRow.add(expr);

      leaves.add(
        Leaf(
          "Элемент [${r + 1}, ${c + 1}] (строка ${r + 1} × столбец ${c + 1})",
          latex: "$expr = ${prods.join(" + ")} = ${answer[r][c].toLatex()}",
        ),
      );
    }
    midGrid.add(midRow);
  }

  final fullLatex =
      "${a.toLatex()} \\cdot ${b.toLatex()} = ${_gridToLatex(midGrid)} = ${answer.toLatex()}";

  return Solution(answer, "Умножение матриц", latex: fullLatex, leaves: leaves);
}

String _rawGridToLatex(List<List<Fraction>> grid, {int? splitCol}) {
  final body = grid
      .map((row) => row.map((e) => e.toLatex()).join(" & "))
      .join(" \\\\ ");

  if (splitCol == null) {
    return "\\begin{pmatrix} $body \\end{pmatrix}";
  }

  final leftCols = "c" * splitCol;
  final rightCols = "c" * (grid.first.length - splitCol);
  return "\\left(\\begin{array}{$leftCols|$rightCols} $body \\end{array}\\right)";
}

String _rowOpLatex(int targetRow, int pivotRow, Fraction factor) {
  final t = targetRow + 1;
  final p = pivotRow + 1;
  final sign = factor < Fraction(0) ? "+" : "-";
  final absFactor = factor.abs();
  final coeff = absFactor.isOne ? "" : "${absFactor.toLatex()} \\cdot ";
  return "R_{$t} \\leftarrow R_{$t} $sign ${coeff}R_{$p}";
}

({Matrix echelon, int swaps, int rank, List<Step> leaves}) _gaussForwardSteps(
  Matrix a,
) {
  final grid = a.data.map((row) => List<Fraction>.from(row)).toList();
  final leaves = <Step>[Leaf("Исходная матрица", latex: _rawGridToLatex(grid))];

  int pivotRow = 0;
  int swaps = 0;

  for (var col = 0; col < a.cols && pivotRow < a.rows; ++col) {
    int? foundRow;
    for (var r = pivotRow; r < a.rows; ++r) {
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

      leaves.add(
        Leaf(
          "Меняем местами строки ${pivotRow + 1} и ${foundRow + 1}",
          latex:
              "R_{${pivotRow + 1}} \\leftrightarrow R_{${foundRow + 1}} \\Rightarrow ${_rawGridToLatex(grid)}",
        ),
      );
    }

    final pivot = grid[pivotRow][col];

    for (var r = pivotRow + 1; r < a.rows; ++r) {
      if (grid[r][col].isZero) continue;

      final factor = grid[r][col] / pivot;
      grid[r][col] = Fraction(0);

      for (var c = col + 1; c < a.cols; ++c) {
        grid[r][c] -= factor * grid[pivotRow][c];
      }

      leaves.add(
        Leaf(
          "Обнуляем элемент [${r + 1}, ${col + 1}]",
          latex:
              "${_rowOpLatex(r, pivotRow, factor)} \\Rightarrow ${_rawGridToLatex(grid)}",
        ),
      );
    }

    pivotRow++;
  }

  return (echelon: Matrix(grid), swaps: swaps, rank: pivotRow, leaves: leaves);
}

Solution<Matrix> rowEchelon(Matrix a) {
  final (:echelon, swaps: _, rank: _, :leaves) = _gaussForwardSteps(a);

  return Solution(
    echelon,
    "Приведение к ступенчатому виду (метод Гаусса)",
    latex: "${a.toLatex()} \\sim ${echelon.toLatex()}",
    leaves: leaves,
  );
}

Solution<int> rank(Matrix a) {
  final (:echelon, swaps: _, :rank, :leaves) = _gaussForwardSteps(a);

  final allLeaves = <Step>[
    Node(
      "Приводим матрицу к ступенчатому виду",
      latex: "${a.toLatex()} \\sim ${echelon.toLatex()}",
      leaves: leaves,
    ),
    Leaf(
      "Считаем количество ненулевых строк в ступенчатой матрице",
      latex: "\\operatorname{rank}(A) = $rank",
    ),
  ];

  return Solution(
    rank,
    "Нахождение ранга матрицы",
    latex: "\\operatorname{rank}${a.toLatex()} = $rank",
    leaves: allLeaves,
  );
}

Solution<Fraction> determinant(Matrix a) {
  if (!a.isSquare) {
    throw CalcException.notSquare();
  }

  if (a.rows == 1) {
    final ans = a[0][0];
    return Solution(
      ans,
      "Определитель матрицы 1×1",
      latex: "${a.toLatex(env: "vmatrix")} = ${ans.toLatex()}",
    );
  }

  if (a.rows == 2) {
    final ans = a[0][0] * a[1][1] - a[0][1] * a[1][0];
    final expr =
        "${_wrap(a[0][0])} \\cdot ${_wrap(a[1][1])} - ${_wrap(a[0][1])} \\cdot ${_wrap(a[1][0])}";
    return Solution(
      ans,
      "Определитель матрицы 2×2",
      latex: "${a.toLatex(env: "vmatrix")} = $expr = ${ans.toLatex()}",
      leaves: [
        Leaf(
          "Вычисляем по формуле главной и побочной диагоналей",
          latex: "$expr = ${ans.toLatex()}",
        ),
      ],
    );
  }

  final (:echelon, :swaps, :rank, :leaves) = _gaussForwardSteps(a);

  if (rank < a.rows) {
    return Solution(
      Fraction(0),
      "Определитель матрицы (метод Гаусса)",
      latex: "${a.toLatex(env: "vmatrix")} = 0",
      leaves: [
        Node("Приводим матрицу к треугольному виду", leaves: leaves),
        const Leaf(
          "Получилась нулевая строка, следовательно матрица вырождена",
          latex: "\\det(A) = 0",
        ),
      ],
    );
  }

  var det = swaps.isOdd ? Fraction(-1) : Fraction(1);
  final diagTerms = <String>[];
  for (var i = 0; i < a.rows; ++i) {
    det *= echelon[i][i];
    diagTerms.add(_wrap(echelon[i][i]));
  }

  final signPrefix = swaps > 0 ? "(-1)^{$swaps} \\cdot " : "";
  final detFormula =
      "$signPrefix${diagTerms.join(" \\cdot ")} = ${det.toLatex()}";

  return Solution(
    det,
    "Определитель матрицы (метод Гаусса)",
    latex: "${a.toLatex(env: "vmatrix")} = ${det.toLatex()}",
    leaves: [
      Node(
        "Приводим матрицу к треугольному виду (перестановок строк: $swaps)",
        latex: "${a.toLatex()} \\sim ${echelon.toLatex()}",
        leaves: leaves,
      ),
      Leaf(
        "Перемножаем элементы главной диагонали с учётом знака перестановок",
        latex: "\\det(A) = $detFormula",
      ),
    ],
  );
}

Solution<Matrix> inverse(Matrix a) {
  if (!a.isSquare) {
    throw CalcException.notSquare();
  }

  final n = a.rows;
  final aug = a.concat(Matrix.identity(n));
  final grid = aug.data.map((row) => List<Fraction>.from(row)).toList();

  final leaves = <Step>[
    Leaf(
      "Составляем расширенную матрицу [A | E]",
      latex: _rawGridToLatex(grid, splitCol: n),
    ),
  ];

  int pivotRow = 0;

  for (var col = 0; col < n && pivotRow < n; ++col) {
    int? foundRow;
    for (var r = pivotRow; r < n; ++r) {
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

      leaves.add(
        Leaf(
          "Меняем местами строки ${pivotRow + 1} и ${foundRow + 1}",
          latex:
              "R_{${pivotRow + 1}} \\leftrightarrow R_{${foundRow + 1}} \\Rightarrow ${_rawGridToLatex(grid, splitCol: n)}",
        ),
      );
    }

    final pivot = grid[pivotRow][col];
    if (!pivot.isOne) {
      for (var c = col; c < 2 * n; ++c) {
        grid[pivotRow][c] = grid[pivotRow][c] / pivot;
      }

      leaves.add(
        Leaf(
          "Нормируем строку ${pivotRow + 1} (делим на ведущий элемент)",
          latex:
              "R_{${pivotRow + 1}} \\leftarrow R_{${pivotRow + 1}} \\div ${_wrap(pivot)} \\Rightarrow ${_rawGridToLatex(grid, splitCol: n)}",
        ),
      );
    }

    for (var r = 0; r < n; ++r) {
      if (r == pivotRow || grid[r][col].isZero) continue;

      final factor = grid[r][col];
      grid[r][col] = Fraction(0);

      for (var c = col + 1; c < 2 * n; ++c) {
        grid[r][c] -= factor * grid[pivotRow][c];
      }

      leaves.add(
        Leaf(
          "Обнуляем элемент [${r + 1}, ${col + 1}]",
          latex:
              "${_rowOpLatex(r, pivotRow, factor)} \\Rightarrow ${_rawGridToLatex(grid, splitCol: n)}",
        ),
      );
    }

    pivotRow++;
  }

  for (var i = 0; i < n; ++i) {
    if (!grid[i][i].isOne) {
      throw CalcException.singular();
    }
  }

  final answer = Matrix(List.generate(n, (r) => grid[r].sublist(n)));

  leaves.add(
    Leaf(
      "В левой части получена единичная матрица E, справа — обратная матрица",
      latex: "A^{-1} = ${answer.toLatex()}",
    ),
  );

  return Solution(
    answer,
    "Нахождение обратной матрицы (метод Гаусса–Жордана)",
    latex: "${a.toLatex()}^{-1} = ${answer.toLatex()}",
    leaves: leaves,
  );
}
