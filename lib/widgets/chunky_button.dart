import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// The app's signature button: a solid face resting on a darker edge that
/// collapses when pressed, so every tap feels physical.
///
/// The outer box always reserves face height + [depth], so a press never
/// reflows the layout around it.
class ChunkyButton extends StatefulWidget {
  const ChunkyButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.color = AppColors.action,
    this.edgeColor = AppColors.actionEdge,
    this.foregroundColor,
    this.height = 60,
    this.depth = 5,
    this.radius = AppRadius.l,
    this.fontSize = 17,
    this.expand = true,
    this.subtitle,
    this.trailing,
  });

  /// Null disables the button (face desaturates, presses do nothing).
  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final Color color;
  final Color edgeColor;

  /// Defaults to whichever of ink/white stays legible on [color] — the lime
  /// action colour and the gold accents are far too bright for white text.
  final Color? foregroundColor;
  final double height;
  final double depth;
  final double radius;
  final double fontSize;
  final bool expand;

  /// Optional second line under the label, e.g. "10 flags · Medium".
  final String? subtitle;

  /// Optional widget pinned to the trailing edge, e.g. a streak pill.
  final Widget? trailing;

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  void _setPressed(bool value) {
    if (!_enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final face = _enabled ? widget.color : widget.color.withValues(alpha: 0.45);
    final edge = _enabled ? widget.edgeColor : widget.edgeColor.withValues(alpha: 0.35);
    final foreground = widget.foregroundColor ?? AppColors.onColor(widget.color);
    final radius = BorderRadius.circular(widget.radius);

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.subtitle == null
          ? widget.label
          : '${widget.label}. ${widget.subtitle}',
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: _enabled
            ? () {
                HapticFeedback.lightImpact();
                widget.onPressed!();
              }
            : null,
        child: SizedBox(
          width: widget.expand ? double.infinity : null,
          height: widget.height + widget.depth,
          child: Stack(
            // Every child is positioned, so without this the Stack has nothing
            // to take its width from and an expand:false button throws.
            fit: StackFit.passthrough,
            children: [
              // Edge — the "side" of the button, visible under the face.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(color: edge, borderRadius: radius),
                ),
              ),
              // Face — slides down onto the edge while held.
              AnimatedPositioned(
                duration: const Duration(milliseconds: 70),
                curve: Curves.easeOut,
                top: _pressed ? widget.depth : 0,
                left: 0,
                right: 0,
                height: widget.height,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: face, borderRadius: radius),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.trailing == null ? AppSpace.l : AppSpace.m,
                    ),
                    child: _FaceContent(
                      label: widget.label,
                      subtitle: widget.subtitle,
                      icon: widget.icon,
                      trailing: widget.trailing,
                      foregroundColor: foreground,
                      fontSize: widget.fontSize,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaceContent extends StatelessWidget {
  const _FaceContent({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.trailing,
    required this.foregroundColor,
    required this.fontSize,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final Color foregroundColor;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment:
          trailing == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.fit(
            context,
            TextStyle(
              color: foregroundColor,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.fit(
              context,
              TextStyle(
                color: foregroundColor.withValues(alpha: 0.85),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );

    // Without a trailing widget the icon and label travel together as one
    // centred group — letting the text column expand would pin the icon to the
    // far edge and leave the label floating away from it.
    if (trailing == null) {
      return Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: foregroundColor, size: 22),
              const SizedBox(width: AppSpace.s),
            ],
            Flexible(child: text),
          ],
        ),
      );
    }

    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, color: foregroundColor, size: 22),
          const SizedBox(width: AppSpace.s),
        ],
        Expanded(child: text),
        const SizedBox(width: AppSpace.s),
        trailing!,
      ],
    );
  }
}

/// Card-shaped sibling of [ChunkyButton] for grid tiles: an icon badge above a
/// title, with the same press physics.
class ChunkyTile extends StatefulWidget {
  const ChunkyTile({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.title,
    this.subtitle,
    this.accent = AppColors.brand,
    this.height = 108,
    this.depth = 4,
    this.row = false,
  });

  final VoidCallback? onPressed;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color accent;
  final double height;
  final double depth;

  /// Lays the icon beside the label instead of above it. Row tiles fit two to
  /// a line at full label width, which is what keeps names like
  /// "Achievements" from being clipped.
  final bool row;

  @override
  State<ChunkyTile> createState() => _ChunkyTileState();
}

class _ChunkyTileState extends State<ChunkyTile> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onPressed == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppRadius.l);
    final enabled = widget.onPressed != null;

    return Opacity(
      // Matches ChunkyButton's disabled treatment: a tile that cannot be
      // tapped has to look like it, or a failed country load reads as a bug.
      opacity: enabled ? 1 : 0.45,
      child: GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onPressed == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              widget.onPressed!();
            },
      child: SizedBox(
        height: widget.height + widget.depth,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.45)
                      : AppColors.neutralEdge,
                  borderRadius: radius,
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 70),
              curve: Curves.easeOut,
              top: _pressed ? widget.depth : 0,
              left: 0,
              right: 0,
              height: widget.height,
              child: Container(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: radius,
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpace.m,
                  vertical: widget.row ? AppSpace.s : AppSpace.m,
                ),
                child: widget.row
                    ? _rowLayout(context, scheme, isDark)
                    : _columnLayout(context, scheme, isDark),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _iconBadge(bool isDark, {double size = 38}) {
    // Blended to a solid pale tint rather than left translucent: an opacity
    // wash picks up whatever is behind it and reads muddy.
    final tint = isDark
        ? widget.accent.withValues(alpha: 0.28)
        : Color.alphaBlend(widget.accent.withValues(alpha: 0.22), Colors.white);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.s),
      ),
      child: Icon(
        widget.icon,
        color: isDark ? widget.accent : _darkenForTint(widget.accent, tint),
        size: size * 0.55,
      ),
    );
  }

  /// Bright accents (lime, gold) are illegible as icons on their own pale
  /// tint, so the icon steps down the same hue until it clears the 3:1 that
  /// WCAG asks of graphical elements — and stops there, rather than darkening
  /// by a fixed amount and turning mid-greens almost black.
  Color _darkenForTint(Color accent, Color tint) {
    var hsl = HSLColor.fromColor(accent);
    var candidate = accent;
    for (var i = 0; i < 12 && _contrast(candidate, tint) < 3.0; i++) {
      hsl = hsl.withLightness((hsl.lightness - 0.04).clamp(0.0, 1.0));
      candidate = hsl.toColor();
    }
    return candidate;
  }

  static double _contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final light = la > lb ? la : lb;
    final dark = la > lb ? lb : la;
    return (light + 0.05) / (dark + 0.05);
  }

  Widget _title(BuildContext context, ColorScheme scheme, {required int maxLines}) => Text(
        widget.title,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.fit(
          context,
          TextStyle(
            // Row tiles sit two to a line, so the type steps down slightly to
            // keep single-word labels like "Achievements" on one line rather
            // than breaking them mid-word.
            fontSize: widget.row ? 13.5 : 14.5,
            fontWeight: FontWeight.w800,
            color: scheme.onSurface,
          ),
        ),
      );

  Widget _subtitle(BuildContext context, ColorScheme scheme) => Text(
        widget.subtitle!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.fit(
          context,
          TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
      );

  Widget _columnLayout(BuildContext context, ColorScheme scheme, bool isDark) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _iconBadge(isDark),
          const Spacer(),
          // Two lines so longer mode names ("Learn & Explore") stay readable
          // instead of being cut off mid-word.
          _title(context, scheme, maxLines: 2),
          if (widget.subtitle != null) _subtitle(context, scheme),
        ],
      );

  Widget _rowLayout(BuildContext context, ColorScheme scheme, bool isDark) => Row(
        children: [
          _iconBadge(isDark, size: 32),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _title(context, scheme, maxLines: 2),
                if (widget.subtitle != null) _subtitle(context, scheme),
              ],
            ),
          ),
        ],
      );
}
