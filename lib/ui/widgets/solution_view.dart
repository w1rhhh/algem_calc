import "package:flutter/material.dart" hide Step;
import "package:flutter_math_fork/flutter_math.dart";

import "../../core/solution.dart";

class SolutionView extends StatefulWidget {
  final Solution<dynamic> solution;

  const SolutionView({super.key, required this.solution});

  @override
  State<SolutionView> createState() => _SolutionViewState();
}

class _SolutionViewState extends State<SolutionView> {
  bool _showSteps = false;
  bool _loadingSteps = false;

  @override
  void didUpdateWidget(covariant SolutionView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.solution != widget.solution) {
      _showSteps = false;
      _loadingSteps = false;
    }
  }

  Future<void> _toggleSteps() async {
    if (_showSteps) {
      setState(() => _showSteps = false);
      return;
    }

    setState(() => _loadingSteps = true);
    await Future<void>.delayed(const Duration(milliseconds: 32));
    if (!mounted) return;
    setState(() {
      _loadingSteps = false;
      _showSteps = true;
    });
  }

  @override
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final sol = widget.solution;

    return Material(
      color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "Ответ",
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    sol.steps.headline,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: cs.onSurface.withValues(alpha: 0.7),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (sol.latex != null) ...[
              const SizedBox(height: 20),
              Center(child: _LatexBox(sol.latex!, fontSize: 19)),
            ],
            if (sol.leaves.isNotEmpty) ...[
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _loadingSteps ? null : _toggleSteps,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: cs.primary,
                    side: BorderSide(color: cs.primary.withValues(alpha: 0.4)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _loadingSteps
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: cs.primary,
                          ),
                        )
                      : Icon(
                          _showSteps
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.auto_awesome_outlined,
                          size: 20,
                        ),
                  label: Text(
                    _loadingSteps
                        ? "Готовим шаги..."
                        : (_showSteps ? "Скрыть решение" : "Показать решение"),
                  ),
                ),
              ),
            ],
            if (_showSteps) ...[
              const SizedBox(height: 16),
              Divider(color: cs.outlineVariant, height: 1),
              const SizedBox(height: 12),
              ...sol.leaves.map((step) => _StepTile(step: step)),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  final Step step;

  const _StepTile({required this.step});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return switch (step) {
      Leaf(:final text, :final latex) => SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: Theme.of(context).textTheme.bodyMedium),
              if (latex != null) ...[
                const SizedBox(height: 6),
                _LatexBox(latex, fontSize: 15),
              ],
            ],
          ),
        ),
      ),
      Node(:final headline, :final latex, :final leaves) => Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 4),
          childrenPadding: const EdgeInsets.only(left: 14, bottom: 8),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          expandedAlignment: Alignment.centerLeft,
          iconColor: cs.primary,
          collapsedIconColor: cs.onSurface.withValues(alpha: 0.6),
          title: Text(
            headline,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: latex != null
              ? Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: _LatexBox(latex, fontSize: 15),
                )
              : null,
          children: leaves.map((child) => _StepTile(step: child)).toList(),
        ),
      ),
    };
  }
}

class _LatexBox extends StatelessWidget {
  final String latex;
  final double fontSize;

  const _LatexBox(this.latex, {required this.fontSize});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Math.tex(
          latex,
          textStyle: TextStyle(fontSize: fontSize, color: cs.onSurface),
          onErrorFallback: (err) =>
              SelectableText(latex, style: TextStyle(color: cs.error)),
        ),
      ),
    );
  }
}
