import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Haptics are optional and never affect the success of a study action.
abstract final class StudyFeedback {
  static const preferenceKey = 'study.haptics';

  static Future<void> select(bool enabled) async {
    if (!enabled) return;
    try {
      await HapticFeedback.selectionClick();
    } catch (_) {
      // Unsupported devices do not need to provide haptics.
    }
  }

  /// Only call after a completed study action is confirmed in local storage.
  static Future<void> complete(bool enabled) async {
    if (!enabled) return;
    try {
      await HapticFeedback.lightImpact();
    } catch (_) {
      // Completion stays successful even without a vibration motor.
    }
  }
}

/// Select a readable on-color without altering the established accent palette.
Color studyInkOn(Color face) {
  final lightContrast = 1.05 / (face.computeLuminance() + .05);
  if (lightContrast >= 4.5) return Colors.white;
  const darkInk = Color(0xff111d24);
  final darkContrast =
      (face.computeLuminance() + .05) / (darkInk.computeLuminance() + .05);
  return darkContrast >= 4.5 ? darkInk : Colors.black;
}

/// A common raised surface with a stable layout: pressing the bubble lowers
/// the face toward its colored base without shifting neighboring controls.
class StudyBubble extends StatefulWidget {
  const StudyBubble({
    super.key,
    required this.child,
    required this.face,
    required this.edge,
    required this.onPressed,
    this.border,
    this.radius = 19,
    this.minHeight = 52,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.haptics = true,
    this.depth = 5,
  });
  final Widget child;
  final Color face, edge;
  final Color? border;
  final double radius, minHeight, depth;
  final EdgeInsets padding;
  final VoidCallback? onPressed;
  final bool haptics;

  @override
  State<StudyBubble> createState() => _StudyBubbleState();
}

class _StudyBubbleState extends State<StudyBubble> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final radius = BorderRadius.circular(widget.radius);
    final shift = widget.onPressed != null && _down ? widget.depth : 0.0;
    return Semantics(
      button: true,
      enabled: widget.onPressed != null,
      child: Padding(
        padding: EdgeInsets.only(bottom: widget.depth),
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, shift, 0),
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              if (widget.depth > shift)
                BoxShadow(
                  color: widget.edge,
                  offset: Offset(0, widget.depth - shift),
                ),
            ],
          ),
          child: Material(
            color: widget.face,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: widget.border ?? widget.face, width: 1.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: radius,
              splashFactory: reduce ? NoSplash.splashFactory : null,
              enableFeedback: false,
              onHighlightChanged: widget.onPressed == null
                  ? null
                  : (pressed) {
                      if (mounted && _down != pressed) {
                        setState(() => _down = pressed);
                      }
                    },
              onTap: widget.onPressed == null
                  ? null
                  : () {
                      StudyFeedback.select(widget.haptics);
                      widget.onPressed!();
                    },
              child: Container(
                constraints: BoxConstraints(minHeight: widget.minHeight),
                padding: widget.padding,
                alignment: Alignment.center,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A raised card for information that is not necessarily tappable.
class StudyRaisedPanel extends StatelessWidget {
  const StudyRaisedPanel({
    super.key,
    required this.child,
    required this.face,
    required this.edge,
    this.padding = const EdgeInsets.all(16),
    this.radius = 21,
  });
  final Widget child;
  final Color face, edge;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: face,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 5))],
      ),
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// Selection bubble fitted to the Material navigation destination. Labels and
/// accessible semantics remain provided by the enclosing NavigationBar.
class StudyTabIcon extends StatelessWidget {
  const StudyTabIcon(this.icon, {super.key});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final face = dark ? const Color(0xff2e4b41) : const Color(0xffd5f5df);
    final edge = dark ? const Color(0xff223931) : const Color(0xffa9dbb9);
    return Container(
      width: 58,
      height: 31,
      margin: const EdgeInsets.only(bottom: 3),
      decoration: BoxDecoration(
        color: face,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 3))],
      ),
      child: Icon(
        icon,
        color: dark ? const Color(0xffc5f1d3) : const Color(0xff1e5637),
      ),
    );
  }
}
