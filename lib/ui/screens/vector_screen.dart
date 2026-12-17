import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "../../core/exception.dart";
import "../../core/solution.dart";
import "../../core/vector.dart";
import "../../core/vector_steps.dart" as vstep;
import "../widgets/math_canvas.dart";
import "../widgets/solution_view.dart";

Solution<dynamic> _solveVectorOp(
  (List<String>, List<String>, List<String>, String) args,
) {
  final (rawA, rawB, rawC, opName) = args;
  final a = Vector(rawA);
  final b = Vector(rawB);
  return switch (opName) {
    "dot" => vstep.dot(a, b),
    "cross" => vstep.cross(a, b),
    "mixed" => vstep.mixed(a, b, Vector(rawC)),
    _ => throw CalcException.invalidFormat(),
  };
}

class VectorScreen extends StatefulWidget {
  const VectorScreen({super.key});

  @override
  State<VectorScreen> createState() => _VectorScreenState();
}

class _VectorScreenState extends State<VectorScreen> {
  static const int _minSize = 1;
  static const int _maxSize = 100;

  int _dim = 3;
  late List<TextEditingController> _controllersA;
  late List<TextEditingController> _controllersB;
  late List<TextEditingController> _controllersC;

  String? _activeOp;
  bool _isLoading = false;
  int _runId = 0;
  Solution<dynamic>? _solution;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controllersA = List.generate(_dim, (_) => TextEditingController());
    _controllersB = List.generate(_dim, (_) => TextEditingController());
    _controllersC = List.generate(_dim, (_) => TextEditingController());
  }

  @override
  void dispose() {
    for (final c in _controllersA) {
      c.dispose();
    }
    for (final c in _controllersB) {
      c.dispose();
    }
    for (final c in _controllersC) {
      c.dispose();
    }
    super.dispose();
  }

  List<TextEditingController> _resizeList(
    List<TextEditingController> oldList,
    int newDim,
  ) {
    final next = List.generate(newDim, (i) {
      if (i < oldList.length) return oldList[i];
      return TextEditingController();
    });
    for (var i = newDim; i < oldList.length; ++i) {
      oldList[i].dispose();
    }
    return next;
  }

  void _resize(int newDim) {
    final clamped = newDim.clamp(_minSize, _maxSize);
    if (clamped == _dim) return;

    final nextA = _resizeList(_controllersA, clamped);
    final nextB = _resizeList(_controllersB, clamped);
    final nextC = _resizeList(_controllersC, clamped);

    setState(() {
      _dim = clamped;
      _controllersA = nextA;
      _controllersB = nextB;
      _controllersC = nextC;
      _activeOp = null;
      _isLoading = false;
      _solution = null;
      _error = null;
      _runId++;
    });
  }

  void _clear() {
    for (final c in _controllersA) {
      c.clear();
    }
    for (final c in _controllersB) {
      c.clear();
    }
    for (final c in _controllersC) {
      c.clear();
    }
    setState(() {
      _activeOp = null;
      _isLoading = false;
      _solution = null;
      _error = null;
      _runId++;
    });
  }

  Future<void> _run(String opName) async {
    if (_activeOp == opName && !_isLoading) {
      setState(() {
        _activeOp = null;
        _solution = null;
        _error = null;
        _runId++;
      });
      return;
    }

    final currentRun = ++_runId;
    final rawA = _controllersA.map((c) => c.text.trim()).toList();
    final rawB = _controllersB.map((c) => c.text.trim()).toList();
    final rawC = _controllersC.map((c) => c.text.trim()).toList();

    setState(() {
      _activeOp = opName;
      _isLoading = true;
      _solution = null;
      _error = null;
    });

    await Future<void>.delayed(const Duration(milliseconds: 24));

    try {
      final sol = await compute(_solveVectorOp, (rawA, rawB, rawC, opName));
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

  Widget _buildVectorRow(String label, List<TextEditingController> list) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 34,
          child: Text(
            "$label =",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: cs.primary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: cs.primary, width: 2.5),
              right: BorderSide(color: cs.primary, width: 2.5),
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(list.length, (i) {
              return Padding(
                padding: EdgeInsets.only(right: i == list.length - 1 ? 0 : 8),
                child: _VectorCell(controller: list[i]),
              );
            }),
          ),
        ),
      ],
    );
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
                      "Векторы a, b, c",
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      "n =",
                      style: TextStyle(
                        color: cs.onSurface.withValues(alpha: 0.6),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _CompactStepper(
                      value: _dim,
                      min: _minSize,
                      max: _maxSize,
                      onChanged: _resize,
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildVectorRow("a", _controllersA),
                      const SizedBox(height: 12),
                      _buildVectorRow("b", _controllersB),
                      const SizedBox(height: 12),
                      _buildVectorRow("c", _controllersC),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _OpButton(
                      label: "a · b",
                      active: _activeOp == "dot",
                      onTap: () => _run("dot"),
                    ),
                    _OpButton(
                      label: "a × b",
                      active: _activeOp == "cross",
                      onTap: () => _run("cross"),
                    ),
                    _OpButton(
                      label: "(a, b, c)",
                      active: _activeOp == "mixed",
                      onTap: () => _run("mixed"),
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

class _VectorCell extends StatefulWidget {
  final TextEditingController controller;

  const _VectorCell({required this.controller});

  @override
  State<_VectorCell> createState() => _VectorCellState();
}

class _VectorCellState extends State<_VectorCell> {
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
          fillColor: cs.surfaceContainerHigh.withValues(alpha: 0.85),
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
