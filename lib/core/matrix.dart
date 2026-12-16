import "exception.dart";
import "fraction.dart";
import "vector.dart";

class Matrix {
  final List<List<Fraction>> data;
  final int rows;
  final int cols;

  Matrix._(List<List<Fraction>> grid)
    : data = List.unmodifiable(
        grid.map((row) => List<Fraction>.unmodifiable(row)),
      ),
      rows = grid.length,
      cols = grid.first.length;

  factory Matrix(Iterable<Iterable<Object>> input) {
    if (input.isEmpty) {
      throw CalcException.isEmpty("[Ошибка] Матрица не может быть пустой.");
    }

    final grid = <List<Fraction>>[];
    int? expectedCols;

    for (final row in input) {
      final parsedRow = row.map((e) => toFraction(e)).toList();
      if (parsedRow.isEmpty) {
        throw CalcException.isEmpty("[Ошибка] Матрица не может быть пустой.");
      }

      expectedCols ??= parsedRow.length;

      if (parsedRow.length != expectedCols) {
        throw CalcException.dimension(
          "[Ошибка] Все строки матрицы должны иметь одинаковую длину.",
        );
      }

      grid.add(parsedRow);
    }

    return Matrix._(grid);
  }

  factory Matrix.zero(int rows, int cols) {
    if (rows <= 0 || cols <= 0) {
      throw CalcException.dimension(
        "[Ошибка] Размерность матрицы должна быть положительной.",
      );
    }

    return Matrix._(
      List.generate(rows, (_) => List.filled(cols, toFraction(0))),
    );
  }

  factory Matrix.identity(int size) {
    if (size <= 0) {
      throw CalcException.dimension(
        "[Ошибка] Размерность матрицы должна быть положительной.",
      );
    }

    return Matrix._(
      List.generate(
        size,
        (i) =>
            List.generate(size, (j) => i == j ? toFraction(1) : toFraction(0)),
      ),
    );
  }

  factory Matrix.fromVectors(List<Vector> vectors, [bool asColumns = true]) {
    if (vectors.isEmpty) {
      throw CalcException.isEmpty("[Ошибка] Матрица не может быть пустой.");
    }

    final size = vectors.first.size;
    for (Vector vector in vectors) {
      if (vector.size != size) {
        throw CalcException.dimension(
          "[Ошибка] Все вектора должны иметь одинаковую длину.",
        );
      }
    }

    if (asColumns) {
      return Matrix._(
        List.generate(
          size,
          (r) => List.generate(vectors.length, (c) => vectors[c][r]),
        ),
      );
    }

    return Matrix._(vectors.map((v) => v.coords).toList());
  }

  bool get isSquare => rows == cols;

  bool get isZero => data.every((row) => row.every((e) => e.isZero));

  List<Fraction> operator [](int row) {
    if (row < 0 || row >= rows) {
      throw CalcException.dimension("[Ошибка] Выход за границы матрицы.");
    }

    return data[row];
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Matrix || rows != other.rows || cols != other.cols) {
      return false;
    }

    for (var r = 0; r < rows; ++r) {
      for (var c = 0; c < cols; ++c) {
        if (data[r][c] != other.data[r][c]) return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(data.expand((row) => row));

  @override
  String toString() => data.map((row) => "[${row.join(", ")}]").join("\n");

  String toLatex({String env = "pmatrix"}) {
    final body = data
        .map((row) => row.map((e) => e.toLatex()).join(" & "))
        .join(" \\\\ ");
    return "\\begin{$env} $body \\end{$env}";
  }

  Matrix _add(Matrix other, [bool isAdd = true]) {
    if (rows != other.rows || cols != other.cols) {
      if (isAdd) {
        throw CalcException.dimension(
          "[Ошибка] Нельзя складывать матрицы разной размерности.",
        );
      } else {
        throw CalcException.dimension(
          "[Ошибка] Нельзя вычитать матрицы разной размерности.",
        );
      }
    }

    List<List<Fraction>> grid = [];

    for (var i = 0; i < rows; ++i) {
      List<Fraction> row = [];
      for (var j = 0; j < cols; ++j) {
        if (isAdd) {
          row.add(data[i][j] + other.data[i][j]);
        } else {
          row.add(data[i][j] - other.data[i][j]);
        }
      }
      grid.add(row);
    }

    return Matrix._(grid);
  }

  Matrix operator +(Matrix other) => _add(other);

  Matrix operator -(Matrix other) => _add(other, false);

  Matrix operator -() {
    if (isZero) {
      return this;
    }

    List<List<Fraction>> grid = [];

    for (var i = 0; i < rows; ++i) {
      List<Fraction> row = [];
      for (var j = 0; j < cols; ++j) {
        row.add(-data[i][j]);
      }
      grid.add(row);
    }

    return Matrix._(grid);
  }

  Matrix operator *(Object other) {
    if (other is Matrix) {
      if (cols != other.rows) {
        throw CalcException.dimension(
          "[Ошибка] Нельзя умножить матрицу ${rows}x$cols на ${other.rows}x${other.cols}.",
        );
      }

      return Matrix._(
        List.generate(rows, (r) {
          return List.generate(other.cols, (c) {
            var sum = Fraction(0);
            for (var k = 0; k < cols; ++k) {
              sum += data[r][k] * other.data[k][c];
            }
            return sum;
          });
        }),
      );
    }

    final factor = toFraction(other);
    return Matrix._(
      data.map((row) => row.map((e) => e * factor).toList()).toList(),
    );
  }

  Matrix transpose() => Matrix._(
    List.generate(cols, (c) => List.generate(rows, (r) => data[r][c])),
  );

  Vector multiplyVector(Vector v) {
    if (cols != v.size) {
      throw CalcException.dimension(
        "[Ошибка] Число столбцов матрицы ($cols) должно совпадать с размерностью вектора (${v.size}).",
      );
    }

    final result = List.generate(rows, (r) {
      var sum = Fraction(0);
      for (var c = 0; c < cols; ++c) {
        sum += data[r][c] * v[c];
      }
      return sum;
    });

    return Vector(result);
  }

  List<List<Fraction>> _copyGrid() =>
      data.map((row) => List<Fraction>.from(row)).toList();

  ({Matrix echelon, int swaps, int rank}) _gaussianElimination() {
    final grid = _copyGrid();
    int pivotRow = 0;
    int swaps = 0;

    for (int col = 0; col < cols && pivotRow < rows; ++col) {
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
      }

      final pivot = grid[pivotRow][col];

      for (var r = pivotRow + 1; r < rows; ++r) {
        if (grid[r][col].isZero) continue;

        final factor = grid[r][col] / pivot;
        grid[r][col] = Fraction(0);

        for (var c = col + 1; c < cols; ++c) {
          grid[r][c] -= factor * grid[pivotRow][c];
        }
      }

      pivotRow++;
    }

    return (echelon: Matrix._(grid), swaps: swaps, rank: pivotRow);
  }

  Matrix toRowEchelon() => _gaussianElimination().echelon;

  int get rank => _gaussianElimination().rank;

  Fraction get det {
    if (!isSquare) {
      throw CalcException.notSquare();
    }

    final (:echelon, :swaps, :rank) = _gaussianElimination();

    if (rank < rows) {
      return Fraction(0);
    }

    var det = swaps.isOdd ? Fraction(-1) : Fraction(1);
    for (var i = 0; i < rows; ++i) {
      det *= echelon.data[i][i];
    }

    return det;
  }

  Matrix concat(Matrix other) {
    if (rows != other.rows) {
      throw CalcException.dimension(
        "[Ошибка] Для объединения число строк должно совпадать ($rows и ${other.rows}).",
      );
    }

    return Matrix._(List.generate(rows, (r) => [...data[r], ...other.data[r]]));
  }

  Matrix toReducedRowEchelon() {
    final grid = _copyGrid();
    int pivotRow = 0;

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
      }

      final pivot = grid[pivotRow][col];
      if (!pivot.isOne) {
        for (var c = col; c < cols; ++c) {
          grid[pivotRow][c] = grid[pivotRow][c] / pivot;
        }
      }

      for (var r = 0; r < rows; ++r) {
        if (r == pivotRow || grid[r][col].isZero) continue;

        final factor = grid[r][col];
        grid[r][col] = Fraction(0);

        for (var c = col + 1; c < cols; ++c) {
          grid[r][c] -= factor * grid[pivotRow][c];
        }
      }

      pivotRow++;
    }

    return Matrix._(grid);
  }

  Matrix inverse() {
    if (!isSquare) {
      throw CalcException.notSquare();
    }

    final rref = concat(Matrix.identity(rows)).toReducedRowEchelon();

    for (var i = 0; i < rows; ++i) {
      if (!rref.data[i][i].isOne) {
        throw CalcException.singular();
      }
    }

    return Matrix._(List.generate(rows, (r) => rref.data[r].sublist(rows)));
  }
}
