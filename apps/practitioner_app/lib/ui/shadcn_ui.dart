import 'package:flutter/material.dart';

class ShadThemeData {
  final Color accent;
  final bool isDark;

  const ShadThemeData({required this.accent, required this.isDark});

  Color get bg => isDark ? const Color(0xFF090D16) : const Color(0xFFF8FAFC);
  Color get card => isDark ? const Color(0xFF111827) : const Color(0xFFFFFFFF);
  Color get muted => isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
  Color get border => isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
  Color get textPrimary => isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  Color get textSecondary => isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
  Color get textMuted => isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  Color get danger => const Color(0xFFDC2626);
  Color get success => const Color(0xFF059669);
  Color get warning => const Color(0xFFD97706);

  static ShadThemeData of(BuildContext context) {
    final theme = Theme.of(context);
    return ShadThemeData(
      accent: theme.colorScheme.primary,
      isDark: theme.brightness == Brightness.dark,
    );
  }
}

class ShadCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final bool gradientTint;

  const ShadCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.onTap,
    this.gradientTint = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final box = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: gradientTint ? null : s.card,
        gradient: gradientTint
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [s.accent.withValues(alpha: s.isDark ? 0.10 : 0.05), s.card],
              )
            : null,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: s.border),
        boxShadow: s.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x080F172A),
                  blurRadius: 6,
                  offset: Offset(0, 1),
                ),
              ],
      ),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return box;
    return GestureDetector(onTap: onTap, child: box);
  }
}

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

    final isPrimary = variant == ShadButtonVariant.primary;
    return Opacity(
      opacity: disabled ? 0.55 : 1.0,
      child: Material(
        color: isPrimary ? Colors.transparent : bg,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: disabled ? null : onPressed,
          child: Container(
            width: fullWidth ? double.infinity : null,
            padding: pad,
            decoration: BoxDecoration(
              gradient: isPrimary
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [s.accent, Color.lerp(s.accent, Colors.black, 0.14)!],
                    )
                  : null,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
              boxShadow: isPrimary && !disabled
                  ? [
                      BoxShadow(
                        color: s.accent.withValues(alpha: 0.22),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

class ShadInput extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool obscureText;
  final TextInputType? keyboardType;
  final int maxLines;
  final Widget? prefix;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;

  const ShadInput({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.obscureText = false,
    this.keyboardType,
    this.maxLines = 1,
    this.prefix,
    this.suffix,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: s.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          maxLines: maxLines,
          onSubmitted: onSubmitted,
          style: TextStyle(fontSize: 13.5, color: s.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(fontSize: 13, color: s.textMuted),
            filled: true,
            fillColor: s.isDark ? const Color(0xFF0F172A) : Colors.white,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            prefixIcon: prefix,
            suffixIcon: suffix,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: s.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: s.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: s.accent, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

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

class ShadSelectOption<T> {
  final T value;
  final String label;
  final String? sublabel;

  const ShadSelectOption({required this.value, required this.label, this.sublabel});
}

class ShadSelect<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<ShadSelectOption<T>> options;
  final ValueChanged<T> onChanged;
  final bool searchable;

  const ShadSelect({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.searchable = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final current = options.where((o) => o.value == value).firstOrNull ?? options.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: s.textPrimary)),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => _openPicker(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: s.isDark ? const Color(0xFF0F172A) : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: s.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    current.label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, color: s.textPrimary),
                  ),
                ),
                Icon(Icons.unfold_more_rounded, size: 17, color: s.textMuted),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openPicker(BuildContext context) async {
    final s = ShadThemeData.of(context);
    String query = '';
    final picked = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: s.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final filtered = query.isEmpty
              ? options
              : options
                  .where((o) =>
                      o.label.toLowerCase().contains(query.toLowerCase()) ||
                      (o.sublabel?.toLowerCase().contains(query.toLowerCase()) ?? false))
                  .toList();
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.65),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(color: s.border, borderRadius: BorderRadius.circular(999)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: s.textPrimary)),
                    if (searchable) ...[
                      const SizedBox(height: 10),
                      TextField(
                        autofocus: false,
                        onChanged: (v) => setSheetState(() => query = v),
                        decoration: InputDecoration(
                          hintText: 'Search...',
                          prefixIcon: Icon(Icons.search, size: 18, color: s.textMuted),
                          isDense: true,
                          filled: true,
                          fillColor: s.bg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: s.border),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (ctx, idx) => Divider(height: 1, color: s.border),
                        itemBuilder: (ctx, idx) {
                          final opt = filtered[idx];
                          final isSel = opt.value == value;
                          return ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            title: Text(
                              opt.label,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                                color: isSel ? s.accent : s.textPrimary,
                              ),
                            ),
                            subtitle: opt.sublabel != null
                                ? Text(opt.sublabel!, style: TextStyle(fontSize: 11.5, color: s.textMuted))
                                : null,
                            trailing: isSel ? Icon(Icons.check_rounded, size: 18, color: s.accent) : null,
                            onTap: () => Navigator.pop(ctx, opt.value),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (picked != null) onChanged(picked);
  }
}

class ShadNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;

  const ShadNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  });
}

class ShadBottomNav extends StatelessWidget {
  final int currentIndex;
  final List<ShadNavItem> items;
  final ValueChanged<int> onTap;

  const ShadBottomNav({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    return Container(
      decoration: BoxDecoration(
        color: s.card,
        border: Border(top: BorderSide(color: s.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: currentIndex == i ? s.accent.withValues(alpha: 0.08) : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                currentIndex == i ? items[i].activeIcon : items[i].icon,
                                size: 21,
                                color: currentIndex == i ? s.accent : s.textMuted,
                              ),
                              if (items[i].badgeCount > 0)
                                Positioned(
                                  right: -8,
                                  top: -4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: s.danger,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '${items[i].badgeCount}',
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            items[i].label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: currentIndex == i ? FontWeight.w700 : FontWeight.w500,
                              color: currentIndex == i ? s.accent : s.textMuted,
                            ),
                          ),
                        ],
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
