import 'package:flutter/material.dart';
import 'shad_theme.dart';

enum ShadBadgeTone { neutral, accent, success, warning, danger }

class ShadBadge extends StatelessWidget {
  final String text;
  final ShadBadgeTone tone;

  const ShadBadge({super.key, required this.text, this.tone = ShadBadgeTone.neutral});

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    Color bg;
    Color fg;
    Color bd;

    switch (tone) {
      case ShadBadgeTone.accent:
        bg = s.accent.withValues(alpha: 0.12);
        fg = s.accent;
        bd = s.accent.withValues(alpha: 0.25);
      case ShadBadgeTone.success:
        bg = s.success.withValues(alpha: 0.12);
        fg = s.success;
        bd = s.success.withValues(alpha: 0.25);
      case ShadBadgeTone.warning:
        bg = s.warning.withValues(alpha: 0.12);
        fg = s.warning;
        bd = s.warning.withValues(alpha: 0.25);
      case ShadBadgeTone.danger:
        bg = s.danger.withValues(alpha: 0.12);
        fg = s.danger;
        bd = s.danger.withValues(alpha: 0.25);
      case ShadBadgeTone.neutral:
        bg = s.muted;
        fg = s.textSecondary;
        bd = s.border;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: bd),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class ShadSegmentedTabs<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool fullWidth;
  final Map<T, IconData>? icons;

  const ShadSegmentedTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.fullWidth = false,
    this.icons,
  });

  Widget _buildTab(BuildContext context, (T, String) item, ShadThemeData s) {
    final isSel = selected == item.$1;
    final iconData = icons?[item.$1];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(item.$1),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: fullWidth ? 8 : 14, vertical: fullWidth ? 10 : 7),
        decoration: BoxDecoration(
          color: isSel ? s.card : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isSel ? Border.all(color: s.border.withValues(alpha: 0.7)) : null,
          boxShadow: isSel && !s.isDark
              ? const [BoxShadow(color: Color(0x0F0F172A), blurRadius: 4, offset: Offset(0, 1))]
              : null,
        ),
        child: Row(
          mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (iconData != null) ...[
              Icon(iconData, size: 15, color: isSel ? s.accent : s.textMuted),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                item.$2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                  color: isSel ? s.textPrimary : s.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: s.muted,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: s.border),
      ),
      child: fullWidth
          ? Row(
              children: [
                for (final item in items) Expanded(child: _buildTab(context, item, s)),
              ],
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final item in items) _buildTab(context, item, s),
                ],
              ),
            ),
    );
  }
}

class ShadCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  const ShadCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: value ? s.accent : s.card,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: value ? s.accent : s.border, width: 1.5),
            ),
            child: value ? const Icon(Icons.check, size: 13, color: Colors.white) : null,
          ),
          const SizedBox(width: 9),
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: s.textPrimary)),
        ],
      ),
    );
  }
}

class ShadSwitchRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const ShadSwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: s.textPrimary)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: TextStyle(fontSize: 12, color: s.textMuted)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 44,
            height: 24,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: value ? s.accent : s.muted,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: value ? s.accent : s.border),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 180),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 18,
                height: 18,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 2, offset: Offset(0, 1))],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ShadMiniSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const ShadMiniSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 38,
        height: 22,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: value ? s.accent : s.muted,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: value ? s.accent : s.border),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 16,
            height: 16,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 2, offset: Offset(0, 1))],
            ),
          ),
        ),
      ),
    );
  }
}

class ShadIconBox extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double size;

  const ShadIconBox({super.key, required this.icon, this.color, this.size = 34});

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final c = color ?? s.accent;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(icon, size: size * 0.52, color: c),
    );
  }
}
