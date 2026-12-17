import "package:flutter/gestures.dart";
import "package:flutter/material.dart";
import "package:flutter/rendering.dart";

class MathCanvas extends StatefulWidget {
  final Widget child;
  final double height;
  final double cellSize;

  const MathCanvas({
    super.key,
    required this.child,
    this.height = 320,
    this.cellSize = 24,
  });

  @override
  State<MathCanvas> createState() => _MathCanvasState();
}

class _MathCanvasState extends State<MathCanvas> {
  final _transformController = TransformationController();
  Size _contentSize = Size.zero;

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  void _resetView() {
    _transformController.value = Matrix4.identity();
  }

  void _onContentSize(Size size) {
    if (_contentSize == size) return;
    setState(() {
      _contentSize = size;
      _transformController.value = Matrix4.identity();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final viewW = constraints.maxWidth;
            final viewH = constraints.maxHeight;
            const pad = 24.0;
            final needsScroll =
                _contentSize.width + pad * 2 > viewW ||
                _contentSize.height + pad * 2 > viewH;

            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _GridPaperPainter(
                      cellSize: widget.cellSize,
                      lineColor: cs.onSurface.withValues(
                        alpha: isDark ? 0.055 : 0.065,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Listener(
                    onPointerSignal: (event) {
                      if (needsScroll && event is PointerScrollEvent) {
                        GestureBinding.instance.pointerSignalResolver.register(
                          event,
                          (_) {},
                        );
                      }
                    },
                    child: InteractiveViewer(
                      transformationController: _transformController,
                      constrained: false,
                      panEnabled: needsScroll,
                      scaleEnabled: needsScroll,
                      boundaryMargin: const EdgeInsets.all(2000),
                      minScale: 0.25,
                      maxScale: 3.0,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: viewW,
                          minHeight: viewH,
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(pad),
                            child: _MeasureSize(
                              onChange: _onContentSize,
                              child: widget.child,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (needsScroll)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Material(
                      color: cs.surfaceContainerHigh.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: _resetView,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Icon(
                            Icons.center_focus_strong_rounded,
                            size: 18,
                            color: cs.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MeasureSize extends SingleChildRenderObjectWidget {
  final ValueChanged<Size> onChange;

  const _MeasureSize({required this.onChange, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasureSize(onChange);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderMeasureSize renderObject,
  ) {
    renderObject.onChange = onChange;
  }
}

class _RenderMeasureSize extends RenderProxyBox {
  ValueChanged<Size> onChange;
  Size? _oldSize;

  _RenderMeasureSize(this.onChange);

  @override
  void performLayout() {
    super.performLayout();
    final newSize = child?.size;
    if (newSize == null || _oldSize == newSize) return;
    _oldSize = newSize;
    WidgetsBinding.instance.addPostFrameCallback((_) => onChange(newSize));
  }
}

class _GridPaperPainter extends CustomPainter {
  final double cellSize;
  final Color lineColor;

  const _GridPaperPainter({required this.cellSize, required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1;

    for (double x = cellSize; x < size.width; x += cellSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = cellSize; y < size.height; y += cellSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPaperPainter old) =>
      old.cellSize != cellSize || old.lineColor != lineColor;
}
