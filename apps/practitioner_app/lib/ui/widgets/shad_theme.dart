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
