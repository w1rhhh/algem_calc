import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "../../core/exception.dart";
import "../../core/matrix.dart";
import "../../core/slae.dart" as slae;
import "../../core/solution.dart";
import "../../core/vector.dart";
import "../widgets/math_canvas.dart";
import "../widgets/solution_view.dart";

Solution<dynamic> _solveSlaeOp(
  (List<List<String>>, List<String>, String) args,
) {
  final (rawA, rawB, method) = args;
  final a = Matrix(rawA);
  final b = Vector(rawB);
  return switch (method) {
    "gauss" => slae.solveGauss(a, b),
    "cramer" => slae.solveCramer(a, b),
    "matrix" => slae.solveMatrix(a, b),
    _ => throw CalcException.invalidFormat(),
  };
}

class SlaeScreen extends StatefulWidget {
  const SlaeScreen({super.key});

  @override
  State<SlaeScreen> createState() => _SlaeScreenState();
}

class _SlaeScreenState extends State<SlaeScreen> {
  static const int _minSize = 1;
  static const int _maxSize = 100;

  int _rows = 3;
  int _cols = 3;
  late List<List<TextEditingController>> _controllersA;
  late List<TextEditingController> _controllersB;

  String? _activeMethod;
  bool _isLoading = false;
  int _runId = 0;
  Solution<dynamic>? _solution;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controllersA = List.generate(
      _rows,
      (_) => List.generate(_cols, (_) => TextEditingController()),
    );
    _controllersB = List.generate(_rows, (_) => TextEditingController());
  }

  @override
  void dispose() {
    for (final row in _controllersA) {
      for (final c in row) {
        c.dispose();
      }
    }
    for (final c in _controllersB) {
      c.dispose();
    }
    super.dispose();
  }

  void _resize(int newRows, int newCols) {
    final rClamped = newRows.clamp(_minSize, _maxSize);
    final cClamped = newCols.clamp(_minSize, _maxSize);
    if (rClamped == _rows && cClamped == _cols) return;

    final nextA = List.generate(rClamped, (r) {
      return List.generate(cClamped, (c) {
        if (r < _rows && c < _cols) return _controllersA[r][c];
        return TextEditingController();
      });
    });

    final nextB = List.generate(rClamped, (r) {
      if (r < _rows) return _controllersB[r];
      return TextEditingController();
    });

    for (var r = 0; r < _rows; ++r) {
      for (var c = 0; c < _cols; ++c) {
        if (r >= rClamped || c >= cClamped) _controllersA[r][c].dispose();
      }
      if (r >= rClamped) _controllersB[r].dispose();
    }

    setState(() {
      _rows = rClamped;
      _cols = cClamped;
      _controllersA = nextA;
      _controllersB = nextB;
      _activeMethod = null;
      _isLoading = false;
      _solution = null;
      _error = null;
      _runId++;
    });
  }

  void _clear() {
    for (final row in _controllersA) {
      for (final c in row) {
        c.clear();
      }
    }
    for (final c in _controllersB) {
      c.clear();
    }
    setState(() {
      _activeMethod = null;
      _isLoading = false;
      _solution = null;
      _error = null;
      _runId++;
    });
  }

  Future<void> _run(String method) async {
    if (_activeMethod == method && !_isLoading) {
      setState(() {
        _activeMethod = null;
        _solution = null;
        _error = null;
        _runId++;
      });
      return;
    }

    final currentRun = ++_runId;
    final rawA = _controllersA
        .map((row) => row.map((c) => c.text.trim()).toList())
        .toList();
    final rawB = _controllersB.map((c) => c.text.trim()).toList();

    setState(() {
      _activeMethod = method;
      _isLoading = true;
      _solution = null;
      _error = null;
    });

    await Future<void>.delayed(const Duration(milliseconds: 24));

    try {
      final sol = await compute(_solveSlaeOp, (rawA, rawB, method));
      if (!mounted || currentRun != _runId) return;

      setState(() {
        _isLoading = false;
        _solution = sol;
      });
    } on CalcException catch (e) {
      if (!mounted || currentRun != _runId) return;

      setState(() {
        _isLoading = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      "Система [A | B]",
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                      ),
                    ),
                    const Spacer(),
                    _CompactStepper(
                      value: _rows,
                      min: _minSize,
                      max: _maxSize,
                      onChanged: (v) => _resize(v, _cols),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        "×",
                        style: TextStyle(
                          color: cs.onSurface.withValues(alpha: 0.5),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _CompactStepper(
                      value: _cols,
                      min: _minSize,
                      max: _maxSize,
                      onChanged: (v) => _resize(_rows, v),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: "Очистить",
                      onPressed: _clear,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: cs.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                MathCanvas(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(color: cs.primary, width: 2.5),
                        right: BorderSide(color: cs.primary, width: 2.5),
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(_rows, (r) {
                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: r == _rows - 1 ? 0 : 8,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(_cols, (c) {
                                    return Padding(
                                      padding: EdgeInsets.only(
                                        right: c == _cols - 1 ? 0 : 8,
                                      ),
                                      child: _SlaeCell(
                                        controller: _controllersA[r][c],
                                      ),
                                    );
                                  }),
                                ),
                              );
                            }),
                          ),
                          Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(_rows, (r) {
                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: r == _rows - 1 ? 0 : 8,
                                ),
                                child: _SlaeCell(
                                  controller: _controllersB[r],
                                  isB: true,
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _OpButton(
                      label: "Гаусс",
                      active: _activeMethod == "gauss",
                      onTap: () => _run("gauss"),
                    ),
                    _OpButton(
                      label: "Крамер",
                      active: _activeMethod == "cramer",
                      onTap: () => _run("cramer"),
                    ),
                    _OpButton(
                      label: "Матричный",
                      active: _activeMethod == "matrix",
                      onTap: () => _run("matrix"),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (_isLoading)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: cs.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Считаем...",
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: cs.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (!_isLoading && _error != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cs.errorContainer,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(color: cs.onErrorContainer),
                    ),
                  ),
                if (!_isLoading && _solution != null)
                  SolutionView(solution: _solution!),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SlaeCell extends StatefulWidget {
  final TextEditingController controller;
  final bool isB;

  const _SlaeCell({required this.controller, this.isB = false});

  @override
  State<_SlaeCell> createState() => _SlaeCellState();
}

class _SlaeCellState extends State<_SlaeCell> {
  final _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (!mounted) return;
      setState(() => _focused = _focusNode.hasFocus);
      if (_focusNode.hasFocus) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_focusNode.hasFocus) return;
          widget.controller.selection = TextSelection(
            baseOffset: 0,
            extentOffset: widget.controller.text.length,
          );
        });
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: 64,
      child: TextField(
        controller: widget.controller,
        focusNode: _focusNode,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        keyboardType: const TextInputType.numberWithOptions(
          signed: true,
          decimal: true,
        ),
        decoration: InputDecoration(
          hintText: _focused ? null : "0",
          hintStyle: TextStyle(color: cs.onSurface.withValues(alpha: 0.28)),
          filled: true,
          fillColor: widget.isB
              ? cs.primary.withValues(alpha: 0.1)
              : cs.surfaceContainerHigh.withValues(alpha: 0.85),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 12,
            horizontal: 6,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: cs.primary, width: 1.5),
          ),
        ),
      ),
    );
  }
}

class _CompactStepper extends StatefulWidget {
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const _CompactStepper({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  State<_CompactStepper> createState() => _CompactStepperState();
}

class _CompactStepperState extends State<_CompactStepper> {
  late final TextEditingController _controller;
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: "${widget.value}");
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_focusNode.hasFocus) return;
          _controller.selection = TextSelection(
            baseOffset: 0,
            extentOffset: _controller.text.length,
          );
        });
      } else {
        _commit();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _CompactStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_focusNode.hasFocus) {
      _controller.text = "${widget.value}";
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _commit() {
    final parsed = int.tryParse(_controller.text.trim());
    if (parsed == null) {
      _controller.text = "${widget.value}";
      return;
    }
    final clamped = parsed.clamp(widget.min, widget.max);
    _controller.text = "$clamped";
    if (clamped != widget.value) {
      widget.onChanged(clamped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => widget.onChanged(widget.value - 1),
            borderRadius: BorderRadius.circular(12),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.remove, size: 16),
            ),
          ),
          SizedBox(
            width: 38,
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 4),
                border: InputBorder.none,
              ),
              onSubmitted: (_) => _commit(),
            ),
          ),
          InkWell(
            onTap: () => widget.onChanged(widget.value + 1),
            borderRadius: BorderRadius.circular(12),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.add, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _OpButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool active;

  const _OpButton({
    required this.label,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: cs.primary.withValues(alpha: 0.25),
        highlightColor: cs.primary.withValues(alpha: 0.12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: active ? cs.primary : cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: active ? cs.primary : cs.outlineVariant),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? cs.onPrimary : cs.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
