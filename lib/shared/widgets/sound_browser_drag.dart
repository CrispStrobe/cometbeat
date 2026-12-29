import 'package:flutter/material.dart';

/// Drag across to the editor. Vertical gestures still scroll the library.
class SoundBrowserDrag<T extends Object> extends StatelessWidget {
  const SoundBrowserDrag({
    required this.data,
    required this.label,
    required this.child,
    super.key,
  });

  final T data;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Draggable<T>(
        data: data,
        affinity: Axis.horizontal,
        hitTestBehavior: HitTestBehavior.opaque,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        maxSimultaneousDrags: 1,
        feedback: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(12),
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 240),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
        childWhenDragging: Opacity(opacity: 0.45, child: child),
        child: child,
      );
}
