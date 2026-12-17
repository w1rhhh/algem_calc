import "exception.dart";
import "fraction.dart";
import "gauss.dart";
import "latex_utils.dart";
import "matrix.dart";
import "solution.dart";

Solution<Matrix> add(Matrix a, Matrix b, {bool isSubtract = false}) {
  final answer = isSubtract ? (a - b) : (a + b);
  final sign = isSubtract ? "-" : "+";
  final head = isSubtract ? "Вычитание матриц" : "Сложение матриц";

  final leaves = <Step>[];
  final midGrid = <List<String>>[];

  for (var r = 0; r < a.rows; ++r) {
    final midRow = <String>[];
    for (var c = 0; c < a.cols; ++c) {
      final expr = "${a[r][c].toLatex()} $sign ${wrapLatex(b[r][c])}";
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
      "${a.toLatex()} $sign ${b.toLatex()} = ${stringGridToLatex(midGrid)} = ${answer.toLatex()}";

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
      final expr = "${wrapLatex(k)} \\cdot ${wrapLatex(a[r][c])}";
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
      "${wrapLatex(k)} \\cdot ${a.toLatex()} = ${stringGridToLatex(midGrid)} = ${answer.toLatex()}";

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
        terms.add("${wrapLatex(a[r][k])} \\cdot ${wrapLatex(b[k][c])}");
        prods.add(wrapLatex(a[r][k] * b[k][c]));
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
      "${a.toLatex()} \\cdot ${b.toLatex()} = ${stringGridToLatex(midGrid)} = ${answer.toLatex()}";

  return Solution(answer, "Умножение матриц", latex: fullLatex, leaves: leaves);
}

Solution<Matrix> rowEchelon(Matrix a) {
  final (:grid, swaps: _, rank: _, :leaves) = gaussForward(
    a.data,
    recordSteps: true,
  );
  final echelon = Matrix(grid);

  return Solution(
    echelon,
    "Приведение к ступенчатому виду (метод Гаусса)",
    latex: "${a.toLatex()} \\sim ${echelon.toLatex()}",
    leaves: leaves,
  );
}

Solution<int> rank(Matrix a) {
  final (:grid, swaps: _, :rank, :leaves) = gaussForward(
    a.data,
    recordSteps: true,
  );
  final echelon = Matrix(grid);

  return Solution(
    rank,
    "Нахождение ранга матрицы",
    latex: "\\mathrm{rank}${a.toLatex()} = $rank",
    leaves: [
      Node(
        "Приводим матрицу к ступенчатому виду",
        latex: "${a.toLatex()} \\sim ${echelon.toLatex()}",
        leaves: leaves,
      ),
      Leaf(
        "Считаем количество ненулевых строк в ступенчатой матрице",
        latex: "\\mathrm{rank}(A) = $rank",
      ),
    ],
  );
}

Solution<Fraction> det(Matrix a, {String label = "\\det(A)"}) {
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
        "${wrapLatex(a[0][0])} \\cdot ${wrapLatex(a[1][1])} - ${wrapLatex(a[0][1])} \\cdot ${wrapLatex(a[1][0])}";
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

  final (:grid, :swaps, :rank, :leaves) = gaussForward(
    a.data,
    recordSteps: true,
  );
  final echelon = Matrix(grid);

  if (rank < a.rows) {
    return Solution(
      Fraction(0),
      "Определитель матрицы (метод Гаусса)",
      latex: "${a.toLatex(env: "vmatrix")} = 0",
      leaves: [
        Node("Приводим матрицу к треугольному виду", leaves: leaves),
        Leaf(
          "Получилась нулевая строка, следовательно матрица вырождена",
          latex: "$label = 0",
        ),
      ],
    );
  }

  var res = swaps.isOdd ? Fraction(-1) : Fraction(1);
  final diagTerms = <String>[];
  for (var i = 0; i < a.rows; ++i) {
    res *= echelon[i][i];
    diagTerms.add(wrapLatex(echelon[i][i]));
  }

  final signPrefix = swaps > 0 ? "(-1)^{$swaps} \\cdot " : "";
  final detFormula =
      "$signPrefix${diagTerms.join(" \\cdot ")} = ${res.toLatex()}";

  return Solution(
    res,
    "Определитель матрицы (метод Гаусса)",
    latex: "${a.toLatex(env: "vmatrix")} = ${res.toLatex()}",
    leaves: [
      Node(
        "Приводим матрицу к треугольному виду (перестановок строк: $swaps)",
        latex: "${a.toLatex()} \\sim ${echelon.toLatex()}",
        leaves: leaves,
      ),
      Leaf(
        "Перемножаем элементы главной диагонали с учётом знака перестановок",
        latex: "$label = $detFormula",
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
  final (:grid, pivotCols: _, colToRow: _, :leaves) = gaussJordan(
    aug.data,
    maxCols: n,
    splitCol: n,
    recordSteps: true,
    initText: "Составляем расширенную матрицу [A | E]",
  );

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
    leaves: [
      Node(
        "Приводим расширенную матрицу [A | E] к виду [E | A⁻¹]",
        latex: "A^{-1} = ${answer.toLatex()}",
        leaves: leaves,
      ),
    ],
  );
}
