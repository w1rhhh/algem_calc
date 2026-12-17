import "exception.dart";
import "fraction.dart";
import "gauss.dart";
import "latex_utils.dart";
import "matrix.dart";
import "matrix_steps.dart" as mstep;
import "solution.dart";
import "vector.dart";

sealed class Result {
  const Result();

  String toLatex();
}

final class UniqueSolution extends Result {
  final Vector solution;
  const UniqueSolution(this.solution);

  @override
  String toString() => "Единственное решение: $solution";

  @override
  String toLatex() => "X = ${solution.toLatex()}";
}

final class NoSolution extends Result {
  const NoSolution();

  @override
  String toString() => "Система несовместна (нет решений).";

  @override
  String toLatex() => "X = \\varnothing";
}

final class InfiniteSolutions extends Result {
  final List<int> basicVars;
  final List<int> freeVars;
  final Map<int, String> expressions;

  const InfiniteSolutions(this.basicVars, this.freeVars, this.expressions);

  @override
  String toString() {
    final basic = basicVars.isEmpty
        ? "нет"
        : basicVars.map((i) => "x${i + 1}").join(", ");
    final free = List.generate(
      freeVars.length,
      (k) => "x${freeVars[k] + 1} = C${k + 1}",
    ).join(", ");
    final eqs = expressions.entries
        .map((e) {
          final clean = e.value
              .replaceAllMapped(
                RegExp(r"\\frac\{([^}]+)\}\{([^}]+)\}"),
                (m) => "${m[1]}/${m[2]}",
              )
              .replaceAll(RegExp(r"[_{}]"), "");
          return "x${e.key + 1} = $clean";
        })
        .join("\n");
    return "Бесконечно много решений.\n"
        "Базисные: $basic\n"
        "Свободные: $free\n"
        "$eqs";
  }

  @override
  String toLatex() {
    final params = List.generate(
      freeVars.length,
      (k) => "C_{${k + 1}}",
    ).join(", ");
    final lines = expressions.entries
        .map((e) => "x_{${e.key + 1}} = ${e.value}")
        .join(" \\\\ ");
    return "\\begin{cases} $lines \\end{cases}, \\quad $params \\in \\mathbb{R}";
  }
}

void _checkSquareSystem(Matrix a, Vector b) {
  if (!a.isSquare) {
    throw CalcException.notSquare();
  }
  if (a.rows != b.size) {
    throw CalcException.dimension(
      "[Ошибка] Число строк матрицы (${a.rows}) должно совпадать с размерностью вектора B (${b.size}).",
    );
  }
}

Matrix _replaceColumn(Matrix a, int col, Vector b) {
  return Matrix(
    List.generate(
      a.rows,
      (r) => List.generate(a.cols, (c) => c == col ? b[r] : a[r][c]),
    ),
  );
}

Solution<Result> solveMatrix(Matrix a, Vector b) {
  _checkSquareSystem(a, b);

  final invSol = mstep.inverse(a);

  final bCol = Matrix.fromVectors([b]);
  final mulSol = mstep.multiply(invSol.answer, bCol);

  final x = invSol.answer.multiplyVector(b);
  final answer = UniqueSolution(x);

  return Solution(
    answer,
    "Решение СЛАУ матричным методом",
    latex: "X = A^{-1} \\cdot B = ${x.toLatex()}",
    leaves: [
      Node(
        "1. Находим обратную матрицу A⁻¹",
        latex: invSol.latex,
        leaves: invSol.leaves,
      ),
      Node(
        "2. Умножаем A⁻¹ на вектор свободных членов B",
        latex: mulSol.latex,
        leaves: mulSol.leaves,
      ),
      Leaf("3. Записываем ответ", latex: answer.toLatex()),
    ],
  );
}

Solution<Result> solveCramer(Matrix a, Vector b) {
  _checkSquareSystem(a, b);

  final mainDetSol = mstep.det(a, label: "\\Delta");
  final delta = mainDetSol.answer;

  if (delta.isZero) {
    throw CalcException.singular();
  }

  final leaves = <Step>[
    Node(
      "1. Находим главный определитель Δ",
      latex: "\\Delta = ${mainDetSol.latex}",
      leaves: mainDetSol.leaves,
    ),
  ];

  final coords = <Fraction>[];
  final xLeaves = <Step>[];

  for (var i = 0; i < a.cols; ++i) {
    final ai = _replaceColumn(a, i, b);
    final detSol = mstep.det(ai, label: "\\Delta_{${i + 1}}");
    final deltaI = detSol.answer;
    final xi = deltaI / delta;

    coords.add(xi);

    leaves.add(
      Node(
        "Находим вспомогательный определитель Δ${i + 1} (заменяем столбец ${i + 1} на B)",
        latex: "\\Delta_{${i + 1}} = ${detSol.latex}",
        leaves: detSol.leaves,
      ),
    );

    xLeaves.add(
      Leaf(
        "Находим x${i + 1}",
        latex:
            "x_{${i + 1}} = \\frac{\\Delta_{${i + 1}}}{\\Delta} = \\frac{${deltaI.toLatex()}}{${delta.toLatex()}} = ${xi.toLatex()}",
      ),
    );
  }

  leaves.add(
    Node("2. Вычисляем неизвестные по формулам Крамера", leaves: xLeaves),
  );

  final x = Vector(coords);
  final answer = UniqueSolution(x);

  return Solution(
    answer,
    "Решение СЛАУ методом Крамера",
    latex: answer.toLatex(),
    leaves: leaves,
  );
}

String _buildExpression(
  Fraction constant,
  List<int> freeVars,
  List<Fraction> row,
) {
  final parts = <String>[];

  if (!constant.isZero) {
    parts.add(constant.toLatex());
  }

  for (var k = 0; k < freeVars.length; ++k) {
    final col = freeVars[k];
    final coeff = -row[col];
    if (coeff.isZero) continue;

    final param = "C_{${k + 1}}";
    final absCoeff = coeff.abs();
    final term = absCoeff.isOne ? param : "${absCoeff.toLatex()}$param";

    if (parts.isEmpty) {
      parts.add(coeff < Fraction(0) ? "-$term" : term);
    } else {
      parts.add(coeff < Fraction(0) ? " - $term" : " + $term");
    }
  }

  return parts.isEmpty ? "0" : parts.join();
}

Solution<Result> solveGauss(Matrix a, Vector b) {
  if (a.rows != b.size) {
    throw CalcException.dimension(
      "[Ошибка] Число строк матрицы (${a.rows}) должно совпадать с размерностью вектора B (${b.size}).",
    );
  }

  final m = a.rows;
  final n = a.cols;
  final aug = a.concat(Matrix.fromVectors([b]));

  final (:grid, :pivotCols, :colToRow, leaves: rrefLeaves) = gaussJordan(
    aug.data,
    maxCols: n,
    splitCol: n,
    recordSteps: true,
    initText: "Составляем расширенную матрицу [A | B]",
  );

  final pivotRow = pivotCols.length;

  final leaves = <Step>[
    Node(
      "1. Приводим расширенную матрицу к улучшенному ступенчатому виду (RREF)",
      latex: gridToLatex(grid, splitCol: n),
      leaves: rrefLeaves,
    ),
  ];

  for (var r = pivotRow; r < m; ++r) {
    if (!grid[r][n].isZero) {
      leaves.add(
        Leaf(
          "В строке ${r + 1} получено противоречие: 0 = ${grid[r][n]}",
          latex: "0 = ${grid[r][n].toLatex()} \\Rightarrow X = \\varnothing",
        ),
      );

      const answer = NoSolution();
      return Solution(
        answer,
        "Решение СЛАУ методом Гаусса",
        latex: answer.toLatex(),
        leaves: leaves,
      );
    }
  }

  if (pivotCols.length == n) {
    final coords = List.generate(n, (i) => grid[i][n]);
    final answer = UniqueSolution(Vector(coords));

    leaves.add(
      Leaf(
        "2. Все переменные базисные, записываем единственное решение",
        latex: answer.toLatex(),
      ),
    );

    return Solution(
      answer,
      "Решение СЛАУ методом Гаусса",
      latex: answer.toLatex(),
      leaves: leaves,
    );
  }

  final freeVars = <int>[
    for (var c = 0; c < n; ++c)
      if (!colToRow.containsKey(c)) c,
  ];

  final basicText = pivotCols.isEmpty
      ? "нет"
      : pivotCols.map((i) => "x${i + 1}").join(", ");
  final freeAssignLatex = List.generate(
    freeVars.length,
    (k) => "x_{${freeVars[k] + 1}} = C_{${k + 1}}",
  ).join(", \\; ");

  leaves.add(
    Leaf(
      "2. Определяем базисные ($basicText) и свободные переменные, вводим параметры",
      latex: freeAssignLatex,
    ),
  );

  final expressions = <int, String>{};
  for (var c = 0; c < n; ++c) {
    final freeIdx = freeVars.indexOf(c);
    if (freeIdx != -1) {
      expressions[c] = "C_{${freeIdx + 1}}";
    } else {
      final r = colToRow[c]!;
      expressions[c] = _buildExpression(grid[r][n], freeVars, grid[r]);
    }
  }

  final answer = InfiniteSolutions(pivotCols, freeVars, expressions);

  leaves.add(
    Leaf(
      "3. Выражаем базисные переменные через свободные",
      latex: answer.toLatex(),
    ),
  );

  return Solution(
    answer,
    "Решение СЛАУ методом Гаусса",
    latex: answer.toLatex(),
    leaves: leaves,
  );
}
