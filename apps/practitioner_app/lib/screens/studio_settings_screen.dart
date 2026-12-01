import 'package:flutter/material.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';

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
        final p = state.profile;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Theme & Appearance', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          body: AppPageContainer(
            children: [
              FadeSlideIn(
                index: 0,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Portfolio & App Accent Theme',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        const SizedBox(height: 4),
                        Text(
                          'Applies to your live booking page and this app.',
                          style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final t in _themes)
                              ChoiceChip(
                                avatar: CircleAvatar(backgroundColor: t.$3, radius: 9),
                                label: Text(t.$2),
                                selected: p?.theme == t.$1,
                                onSelected: state.isBusy ? null : (_) => _updateTheme(context, t.$1),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(
                index: 1,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('App Display Mode', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        const SizedBox(height: 12),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(value: false, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
                            ButtonSegment(value: true, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
                          ],
                          selected: {state.darkMode},
                          onSelectionChanged: (s) => state.setDarkMode(s.first),
                        ),
                      ],
                    ),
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
