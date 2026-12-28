import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/motion_tokens.dart';

/// Tactile press-scale wrapper safe inside scrollables and under reduced motion.
///
/// Uses raw pointer tracking with [kTouchSlop] cancellation so quick taps inside
/// `ListView`/`GridView` still register visually, guarantees at least a
/// 48x48 logical pixel hit area, and falls back to a crisp opacity dim when
/// `MediaQuery.disableAnimationsOf(context)` is enabled.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.onPressed,
    required this.child,
    this.onLongPress,
    this.scaleDown = 0.97,
    this.haptic = false,
    this.semanticLabel,
    this.alignment = Alignment.center,
    this.minTouchTarget = true,
  });

  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final Widget child;
  final double scaleDown;
  final bool haptic;
  final String? semanticLabel;
  final Alignment alignment;
  final bool minTouchTarget;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;
  Offset? _pointerDownPos;

  @override
  void didUpdateWidget(covariant PressableScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    final isDisabled = widget.onPressed == null && widget.onLongPress == null;
    if (isDisabled && _pressed) {
      _pressed = false;
      _pointerDownPos = null;
    }
  }

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null && widget.onLongPress == null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final animated = reduceMotion
        ? AnimatedOpacity(
            opacity: _pressed ? 0.72 : 1.0,
            duration: const Duration(milliseconds: 80),
            curve: kEaseOut,
            child: widget.child,
          )
        : AnimatedScale(
            scale: _pressed ? widget.scaleDown : 1.0,
            alignment: widget.alignment,
            duration: kDurationPress,
            curve: kEaseOut,
            child: widget.child,
          );

    final target = widget.minTouchTarget
        ? ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: kMinInteractiveDimension,
              minHeight: kMinInteractiveDimension,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: animated,
            ),
          )
        : animated;

    return Semantics(
      button: true,
      enabled: !disabled,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: disabled
            ? null
            : (event) {
                _pointerDownPos = event.position;
                _setPressed(true);
              },
        onPointerMove: disabled
            ? null
            : (event) {
                final origin = _pointerDownPos;
                if (origin != null &&
                    (event.position - origin).distance > kTouchSlop) {
                  _pointerDownPos = null;
                  _setPressed(false);
                }
              },
        onPointerUp: disabled
            ? null
            : (_) {
                _pointerDownPos = null;
                _setPressed(false);
              },
        onPointerCancel: disabled
            ? null
            : (_) {
                _pointerDownPos = null;
                _setPressed(false);
              },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed == null
              ? null
              : () {
                  if (widget.haptic) {
                    HapticFeedback.selectionClick();
                  }
                  widget.onPressed?.call();
                },
          onLongPress: widget.onLongPress == null
              ? null
              : () {
                  if (widget.haptic) {
                    HapticFeedback.lightImpact();
                  }
                  widget.onLongPress?.call();
                },
          child: target,
        ),
      ),
    );
  }
}
