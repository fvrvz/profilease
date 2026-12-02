import 'package:flutter/material.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';
import '../ui/format_helpers.dart';
import '../ui/shadcn_ui.dart';

const _themes = <(String, String, Color)>[
  ('medical-teal', 'Medical Teal', Color(0xFF0D9488)),
  ('academic-indigo', 'Academic Indigo', Color(0xFF4F46E5)),
  ('warm-amber', 'Warm Amber', Color(0xFFD97706)),
  ('emerald-care', 'Emerald Care', Color(0xFF059669)),
  ('crimson-bold', 'Crimson Bold', Color(0xFFE11D48)),
  ('editorial-obsidian', 'Obsidian', Color(0xFF2563EB)),
];

class StudioSettingsScreen extends StatelessWidget {
  final PortalState state;

  const StudioSettingsScreen({super.key, required this.state});

  Future<void> _updateTheme(BuildContext context, String themeId) async {
    try {
      await state.updateProfile({'theme': themeId});
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Theme color updated!')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final s = ShadThemeData.of(context);
        final p = state.profile;
        final deviceCurrency = detectDeviceCurrency();
        final deviceDateFmt = detectDeviceDateFormat();

        return Scaffold(
          appBar: AppBar(
            title: Text('Theme, Region & Formats',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: s.textPrimary)),
          ),
          body: AppPageContainer(
            children: [
              FadeSlideIn(
                index: 0,
                child: ShadCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Portfolio & App Accent Theme',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: s.textPrimary)),
                      const SizedBox(height: 4),
                      Text(
                        'Applies to your live booking page and this app.',
                        style: TextStyle(fontSize: 12.5, color: s.textMuted),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final t in _themes)
                            GestureDetector(
                              onTap: state.isBusy ? null : () => _updateTheme(context, t.$1),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                decoration: BoxDecoration(
                                  color: p?.theme == t.$1 ? t.$3.withValues(alpha: 0.1) : s.bg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: p?.theme == t.$1 ? t.$3 : s.border,
                                    width: p?.theme == t.$1 ? 1.6 : 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(color: t.$3, shape: BoxShape.circle),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      t.$2,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: p?.theme == t.$1 ? FontWeight.w700 : FontWeight.w500,
                                        color: s.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(
                index: 1,
                child: ShadCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('App Display Mode',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: s.textPrimary)),
                      const SizedBox(height: 12),
                      ShadSegmentedTabs<bool>(
                        selected: state.darkMode,
                        onChanged: state.setDarkMode,
                        fullWidth: true,
                        icons: const {
                          false: Icons.light_mode_rounded,
                          true: Icons.dark_mode_rounded,
                        },
                        items: const [
                          (false, 'Light Mode'),
                          (true, 'Dark Mode'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(
                index: 2,
                child: ShadCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const ShadIconBox(icon: Icons.language_rounded, color: Color(0xFF0D9488)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Region & Display Formats',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700, fontSize: 15.5, color: s.textPrimary)),
                                Text(
                                  'Device detected: ${currencySymbol(deviceCurrency).trim()} ($deviceCurrency) • $deviceDateFmt',
                                  style: TextStyle(fontSize: 12, color: s.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ShadSelect<String>(
                        label: 'Preferred Display Currency',
                        value: currencyOptions.any((c) => c.value == state.displayCurrency)
                            ? state.displayCurrency
                            : 'USD',
                        options: currencyOptions,
                        searchable: true,
                        onChanged: state.setDisplayCurrency,
                      ),
                      const SizedBox(height: 14),
                      Text('Time Format',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: s.textPrimary)),
                      const SizedBox(height: 6),
                      ShadSegmentedTabs<String>(
                        selected: state.timeFormat,
                        onChanged: state.setTimeFormat,
                        fullWidth: true,
                        icons: const {
                          '12h': Icons.schedule_rounded,
                          '24h': Icons.timelapse_rounded,
                        },
                        items: const [
                          ('12h', '12-Hour (AM/PM)'),
                          ('24h', '24-Hour'),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ShadSelect<String>(
                        label: 'Date Format',
                        value: state.dateFormat,
                        options: const [
                          ShadSelectOption(value: 'MMM d, yyyy', label: 'Dec 2, 2026', sublabel: 'MMM d, yyyy'),
                          ShadSelectOption(value: 'dd/MM/yyyy', label: '02/12/2026', sublabel: 'DD/MM/YYYY'),
                          ShadSelectOption(value: 'MM/dd/yyyy', label: '12/02/2026', sublabel: 'MM/DD/YYYY'),
                          ShadSelectOption(value: 'yyyy-MM-dd', label: '2026-12-02', sublabel: 'ISO YYYY-MM-DD'),
                        ],
                        onChanged: state.setDateFormat,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
