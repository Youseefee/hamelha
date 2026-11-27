import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hammelni/theme/app_theme.dart';

/// Hard-edged Neo-Brutalist card with 2px solid border and 0-blur offset shadow.
class NeoCard extends StatefulWidget {
  const NeoCard({
    super.key,
    required this.child,
    this.color,
    this.padding,
    this.onTap,
    this.shadowOffset = 4,
    this.borderWidth = 2,
    this.radius = 6,
    this.borderColor,
    this.shadowColor,
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final double shadowOffset;
  final double borderWidth;
  final double radius;
  final Color? borderColor;
  final Color? shadowColor;

  @override
  State<NeoCard> createState() => _NeoCardState();
}

class _NeoCardState extends State<NeoCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    final bg = widget.color ?? pal.surface;
    final border = widget.borderColor ?? pal.border;
    final shadow = widget.shadowColor ?? pal.shadow;
    final shift = (_pressed && widget.onTap != null)
        ? math.min(2.0, widget.shadowOffset)
        : 0.0;
    final currentShadow = math.max(0.0, widget.shadowOffset - shift);

    Widget content = widget.padding != null
        ? Padding(padding: widget.padding!, child: widget.child)
        : widget.child;

    if (widget.onTap != null) {
      content = InkWell(
        borderRadius: BorderRadius.circular(widget.radius),
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: content,
      );
    }

    content = Material(
      type: MaterialType.transparency,
      child: content,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(shift, shift, 0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(color: border, width: widget.borderWidth),
        boxShadow: currentShadow > 0
            ? <BoxShadow>[
                BoxShadow(
                  color: shadow,
                  offset: Offset(currentShadow, currentShadow),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          math.max(0, widget.radius - widget.borderWidth),
        ),
        child: content,
      ),
    );
  }
}

/// High-contrast Neo-Brutalist button with tactile press-down shadow collapse.
class NeoButton extends StatefulWidget {
  const NeoButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.shadowColor,
    this.height = 48,
    this.fullWidth = true,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? shadowColor;
  final double height;
  final bool fullWidth;
  final bool busy;

  @override
  State<NeoButton> createState() => _NeoButtonState();
}

class _NeoButtonState extends State<NeoButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    final enabled = widget.onPressed != null && !widget.busy;
    final bg = widget.backgroundColor ?? pal.primaryActionBg;
    final fg = widget.foregroundColor ?? pal.primaryActionFg;
    final shadow = widget.shadowColor ??
        (bg == AppColors.ink
            ? (pal.isDark ? AppColors.yellow : AppColors.yellow)
            : pal.shadow);

    final shift = (_pressed && enabled) ? 2.0 : 0.0;
    final offset = enabled ? (3.0 - shift) : 0.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOutCubic,
      width: widget.fullWidth ? double.infinity : null,
      height: widget.height,
      transform: Matrix4.translationValues(shift, shift, 0),
      decoration: BoxDecoration(
        color: enabled ? bg : bg.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: pal.border,
          width: 2,
        ),
        boxShadow: offset > 0
            ? <BoxShadow>[
                BoxShadow(
                  color: shadow,
                  offset: Offset(offset, offset),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(5),
          onTap: enabled ? widget.onPressed : null,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize:
                  widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.busy) ...[
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: fg,
                    ),
                  ),
                  const SizedBox(width: 10),
                ] else if (widget.icon != null) ...[
                  Icon(widget.icon, color: fg, size: 20),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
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

/// Circular Neo-Brutalist icon button matching the reference card action circles.
class NeoCircleIconBtn extends StatelessWidget {
  const NeoCircleIconBtn({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.backgroundColor,
    this.foregroundColor,
    this.size = 40,
    this.iconSize = 20,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    final bg = backgroundColor ?? pal.surface;
    final fg = foregroundColor ?? pal.ink;

    final btn = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: onPressed != null ? bg : bg.withValues(alpha: 0.5),
        shape: BoxShape.circle,
        border: Border.all(color: pal.border, width: 2),
        boxShadow: onPressed != null
            ? <BoxShadow>[
                BoxShadow(
                  color: pal.shadow,
                  offset: const Offset(2, 2),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Icon(
            icon,
            size: iconSize,
            color: onPressed != null ? fg : fg.withValues(alpha: 0.4),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

/// Crisp Neo-Brutalist metadata tag.
class NeoTag extends StatelessWidget {
  const NeoTag({
    super.key,
    required this.text,
    this.backgroundColor,
    this.foregroundColor,
    this.icon,
  });

  final String text;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    final bg = backgroundColor ?? pal.yellow;
    final fg = foregroundColor ?? AppColors.ink;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: pal.border, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: fg,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tilted electric-yellow highlight block behind bold Arabic display words,
/// directly inspired by the "أسهل" block in the reference design.
class NeoHighlightWord extends StatelessWidget {
  const NeoHighlightWord({
    super.key,
    required this.text,
    this.fontSize = 26,
    this.angle = -0.04,
  });

  final String text;
  final double fontSize;
  final double angle;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
        decoration: BoxDecoration(
          color: AppColors.yellow,
          border: Border.all(color: pal.border, width: 2),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: pal.shadow,
              offset: const Offset(3, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: AppColors.ink,
            height: 1.15,
          ),
        ),
      ),
    );
  }
}

/// Crisp 4-point geometric sparkle accent (as seen in Image 3).
class NeoSparkle extends StatelessWidget {
  const NeoSparkle({
    super.key,
    this.size = 24,
    this.color = AppColors.yellow,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pal = NeoPalette.of(context);
    return CustomPaint(
      size: Size.square(size),
      painter: _SparklePainter(fillColor: color, strokeColor: pal.border),
    );
  }
}

class _SparklePainter extends CustomPainter {
  const _SparklePainter({
    required this.fillColor,
    required this.strokeColor,
  });

  final Color fillColor;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final path = Path()
      ..moveTo(cx, 0)
      ..quadraticBezierTo(cx, cy, w, cy)
      ..quadraticBezierTo(cx, cy, cx, h)
      ..quadraticBezierTo(cx, cy, 0, cy)
      ..quadraticBezierTo(cx, cy, cx, 0)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklePainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.strokeColor != strokeColor;
}
