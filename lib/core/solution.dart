sealed class Step {
  const Step();

  @override
  String toString([int depth = 0]) {
    final curr = "  " * depth;
    return switch (this) {
      Leaf(:final text, :final latex) =>
        "$curr- $text${latex != null ? ": $latex" : ""}\n",
      Node(:final headline, :final latex, :final leaves) =>
        "$curr* $headline${latex != null ? ": $latex" : ""}\n"
            "${leaves.map((s) => s.toString(depth + 1)).join()}",
    };
  }
}

final class Node extends Step {
  final String headline;
  final String? latex;
  final List<Step> leaves;

  Node(this.headline, {this.latex, List<Step> leaves = const []})
    : leaves = List.unmodifiable(leaves);
}

final class Leaf extends Step {
  final String text;
  final String? latex;

  const Leaf(this.text, {this.latex});
}

class Solution<T> {
  final T answer;
  final Node steps;

  Solution(
    this.answer,
    String headline, {
    String? latex,
    List<Step> leaves = const [],
  }) : steps = Node(headline, latex: latex, leaves: leaves);

  @override
  String toString() => "$steps[ОТВЕТ] $answer";

  String? get latex => steps.latex;
  List<Step> get leaves => steps.leaves;
}
