import 'package:flutter/material.dart';
import 'shad_theme.dart';

enum ShadButtonVariant { primary, secondary, outline, ghost, destructive }

class ShadButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final ShadButtonVariant variant;
  final bool loading;
  final bool compact;
  final bool fullWidth;

  const ShadButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.variant = ShadButtonVariant.primary,
    this.loading = false,
    this.compact = false,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final disabled = onPressed == null || loading;

    Color bg;
    Color fg;
    Color? borderColor;

    switch (variant) {
      case ShadButtonVariant.primary:
        bg = s.accent;
        fg = Colors.white;
        borderColor = s.accent;
      case ShadButtonVariant.secondary:
        bg = s.muted;
        fg = s.textPrimary;
        borderColor = s.border;
      case ShadButtonVariant.outline:
        bg = s.card;
        fg = s.textPrimary;
        borderColor = s.border;
      case ShadButtonVariant.ghost:
        bg = Colors.transparent;
        fg = s.textSecondary;
        borderColor = Colors.transparent;
      case ShadButtonVariant.destructive:
        bg = s.danger;
        fg = Colors.white;
        borderColor = s.danger;
    }

    final pad = compact
        ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
        : const EdgeInsets.symmetric(horizontal: 16, vertical: 11);

    final content = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading) ...[
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          ),
          const SizedBox(width: 8),
        ] else if (icon != null) ...[
          Icon(icon, size: compact ? 14 : 16, color: fg),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 12.5 : 13.5,
              fontWeight: FontWeight.w600,
              color: fg,
              letterSpacing: -0.1,
            ),
          ),
        ),
      ],
    );

    return Opacity(
      opacity: disabled ? 0.55 : 1.0,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: disabled ? null : onPressed,
          child: Container(
            width: fullWidth ? double.infinity : null,
            padding: pad,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}
