import "fraction.dart";

String wrapLatex(Fraction f) =>
    f < Fraction(0) ? "\\left(${f.toLatex()}\\right)" : f.toLatex();

String stringGridToLatex(List<List<String>> grid, {String env = "pmatrix"}) {
  final body = grid.map((row) => row.join(" & ")).join(" \\\\ ");
  return "\\begin{$env} $body \\end{$env}";
}

String gridToLatex(List<List<Fraction>> grid, {int? splitCol}) {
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

String rowOpLatex(int targetRow, int pivotRow, Fraction factor) {
  final t = targetRow + 1;
  final p = pivotRow + 1;
  final sign = factor < Fraction(0) ? "+" : "-";
  final absFactor = factor.abs();
  final coeff = absFactor.isOne ? "" : "${absFactor.toLatex()} \\cdot ";
  return "R_{$t} \\leftarrow R_{$t} $sign ${coeff}R_{$p}";
}
