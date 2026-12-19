import 'package:flutter/widgets.dart';

import '../animations/expressive_springs.dart';
import '../animations/spring_value_controller.dart';

/// Tracks which member of a button group is currently pressed.
///
/// A pressed button pushes its neighbours down to [NeighborSquishItem.squishScale]
/// (default 0.92) with a spring — the "neighbour squish" Material 3 Expressive
/// button behaviour.
class NeighborSquishController extends ChangeNotifier {
  int? _pressedIndex;

  /// Index of the currently held button, or `null`.
  int? get pressedIndex => _pressedIndex;

  void setPressed(int index, bool pressed) {
    final int? next = pressed ? index : (_pressedIndex == index ? null : _pressedIndex);
    if (next == _pressedIndex) return;
    _pressedIndex = next;
    notifyListeners();
  }
}

/// Wraps one member of a [NeighborSquishController] group.
///
/// It compresses itself with a spring whenever *another* index is held. Wrap
/// the presses of the child in `ExpressivePressable(onPressChanged: ...)` and
/// forward those events to [NeighborSquishController.setPressed].
class NeighborSquishItem extends StatefulWidget {
  const NeighborSquishItem({
    super.key,
    required this.controller,
    required this.index,
    required this.child,
    this.squishScale = 0.92,
  });

  final NeighborSquishController controller;
  final int index;
  final Widget child;
  final double squishScale;

  @override
  State<NeighborSquishItem> createState() => _NeighborSquishItemState();
}

class _NeighborSquishItemState extends State<NeighborSquishItem>
    with SingleTickerProviderStateMixin {
  late final SpringValueController _scale;

  @override
  void initState() {
    super.initState();
    _scale = SpringValueController(
      vsync: this,
      initialValue: 1.0,
      spec: ExpressiveSprings.squish(),
    );
    widget.controller.addListener(_onGroupChanged);
  }

  @override
  void didUpdateWidget(NeighborSquishItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onGroupChanged);
      widget.controller.addListener(_onGroupChanged);
      _onGroupChanged();
    }
  }

  void _onGroupChanged() {
    final int? active = widget.controller.pressedIndex;
    final bool squish = active != null && active != widget.index;
    _scale.animateTo(
      squish ? widget.squishScale : 1.0,
      spec: ExpressiveSprings.squish(),
    );
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onGroupChanged);
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scale,
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        return Transform.scale(scale: _scale.value, child: child);
      },
    );
  }
}
