import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Tiny layout observer that reports a child's size changes without rebuilding
/// the surrounding subtree. Used to keep the message list's bottom padding in
/// sync with a multi-line composer.
class MeasureSize extends SingleChildRenderObjectWidget {
  const MeasureSize({super.key, required this.onChange, required super.child});

  final ValueChanged<Size> onChange;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderMeasureSize(onChange);
  }

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderMeasureSize).onChange = onChange;
  }
}

class _RenderMeasureSize extends RenderProxyBox {
  _RenderMeasureSize(this.onChange);

  ValueChanged<Size> onChange;
  Size? _lastSize;

  @override
  void performLayout() {
    super.performLayout();
    final Size next = size;
    if (_lastSize != next) {
      _lastSize = next;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        onChange(next);
      });
    }
  }
}
