import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';
import '../theme/rpg_theme.dart';

enum PixelButtonVariant { primary, secondary, ghost, danger }

/// Tactile Cozy Pixel RPG button with guaranteed >= 48dp touch target,
/// visible keyboard focus ring, pointer cursor, and stable layout bounds.
class PixelButton extends StatefulWidget {
  const PixelButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leading,
    this.variant = PixelButtonVariant.primary,
    this.expand = false,
    this.isLoading = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? leading;
  final PixelButtonVariant variant;
  final bool expand;
  final bool isLoading;
  final String? semanticLabel;

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final reduceMotion = context.reduceMotion;

    final (Color bg, Color fg, Color border) = switch (widget.variant) {
      PixelButtonVariant.primary => (
        palette.gold,
        palette.onAccent,
        palette.border,
      ),
      PixelButtonVariant.secondary => (
        palette.surface,
        palette.ink,
        palette.border,
      ),
      PixelButtonVariant.ghost => (
        Colors.transparent,
        palette.ink,
        palette.borderSubtle,
      ),
      PixelButtonVariant.danger => (
        palette.danger,
        palette.onAccent,
        palette.border,
      ),
    };

    Color effectiveBg = bg;
    if (!_enabled) {
      effectiveBg = palette.surfaceAlt;
    } else if (_pressed) {
      effectiveBg = Color.alphaBlend(
        palette.shadow.withValues(alpha: 0.16),
        bg,
      );
    } else if (_hovered) {
      effectiveBg = Color.alphaBlend(
        palette.surfaceHighlight.withValues(alpha: 0.16),
        bg,
      );
    }

    final effectiveFg = _enabled ? fg : palette.inkMuted;
    final effectiveBorder = _focused
        ? palette.focusRing
        : (_enabled ? border : palette.borderSubtle);

    final showShadow = _enabled && widget.variant != PixelButtonVariant.ghost;

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel ?? widget.label,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (_enabled) widget.onPressed?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
          onTap: _enabled ? widget.onPressed : null,
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : AppConstants.pressDuration,
            constraints: BoxConstraints(
              minHeight: AppConstants.minTouchTarget,
              minWidth: widget.expand ? double.infinity : 48,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spaceLg,
              vertical: AppConstants.spaceMd,
            ),
            decoration: BoxDecoration(
              color: effectiveBg,
              border: Border.all(
                color: effectiveBorder,
                width: _focused ? 2.5 : AppConstants.pixelBorderWidth,
              ),
              boxShadow: showShadow
                  ? [
                      BoxShadow(
                        color: palette.shadow.withValues(alpha: 0.35),
                        offset: _pressed
                            ? const Offset(1, 1)
                            : const Offset(2, 2),
                        blurRadius: 0,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.isLoading) ...[
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: effectiveFg,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spaceSm),
                ] else if (widget.leading != null) ...[
                  widget.leading!,
                  const SizedBox(width: AppConstants.spaceSm),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: RpgTheme.pixelDisplay(
                      color: effectiveFg,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
