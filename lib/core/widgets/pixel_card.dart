import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';
import '../theme/rpg_theme.dart';

/// Coherent single Cozy Pixel RPG card component.
///
/// Features a crisp 2px pixel outline, top-left inner bevel highlight, and a
/// hard 0-blur offset drop shadow. Interactive cards change surface/border
/// emphasis cleanly without shifting outer layout bounds.
class PixelCard extends StatefulWidget {
  const PixelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppConstants.spaceLg),
    this.backgroundColor,
    this.borderColor,
    this.accentBarColor,
    this.onTap,
    this.semanticLabel,
    this.showShadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? accentBarColor;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool showShadow;

  @override
  State<PixelCard> createState() => _PixelCardState();
}

class _PixelCardState extends State<PixelCard> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final interactive = widget.onTap != null;
    final reduceMotion = context.reduceMotion;

    final baseBg = widget.backgroundColor ?? palette.surface;
    final bg = _pressed
        ? palette.surfaceAlt
        : (_hovered && interactive ? palette.surfaceHighlight : baseBg);
    final outline = _focused
        ? palette.focusRing
        : (widget.borderColor ?? palette.border);

    final shadowOffset = widget.showShadow
        ? (_pressed
            ? const Offset(1, 1)
            : const Offset(
                AppConstants.pixelShadowOffset,
                AppConstants.pixelShadowOffset,
              ))
        : Offset.zero;

    Widget cardBody = AnimatedContainer(
      duration: reduceMotion ? Duration.zero : AppConstants.pressDuration,
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(
          color: outline,
          width: AppConstants.pixelBorderWidth,
        ),
        boxShadow: widget.showShadow
            ? [
                BoxShadow(
                  color: palette.shadow.withValues(alpha: 0.35),
                  offset: shadowOffset,
                  blurRadius: 0,
                  spreadRadius: 0,
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.accentBarColor != null)
            Container(height: 4, color: widget.accentBarColor),
          Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: palette.surfaceHighlight.withValues(alpha: 0.65),
                  width: 1.5,
                ),
                left: BorderSide(
                  color: palette.surfaceHighlight.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
            ),
            padding: widget.padding,
            child: widget.child,
          ),
        ],
      ),
    );

    if (!interactive) return cardBody;

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        onShowHoverHighlight: (value) => setState(() => _hovered = value),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onTap,
          child: cardBody,
        ),
      ),
    );
  }
}
