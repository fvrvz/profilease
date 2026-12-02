import 'package:flutter/material.dart';
import '../../services/notification_service.dart';
import '../../services/portal_state.dart';
import '../../ui/shadcn_ui.dart';

Future<void> showTonePickerSheet(BuildContext context, PortalState state) async {
  final s = ShadThemeData.of(context);
  final tones = await NotificationService.instance.listAvailableTones();
  if (!context.mounted) return;

  String selectedTone = tones.any((t) => t.id == state.alertTone) ? state.alertTone : 'native';
  String? playingTone;
  String query = '';

  final applied = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: s.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final filtered = query.isEmpty
              ? tones
              : tones.where((t) {
                  final q = query.toLowerCase();
                  return t.label.toLowerCase().contains(q) || t.sublabel.toLowerCase().contains(q);
                }).toList();

          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: s.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Notification Alert Tone',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: s.textPrimary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Tap any tone to preview, then apply.',
                              style: TextStyle(fontSize: 12, color: s.textMuted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, size: 20, color: s.textMuted),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                if (tones.length > 6)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: TextField(
                      onChanged: (v) => setModalState(() => query = v.trim()),
                      style: TextStyle(fontSize: 13, color: s.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Search phone alert tones...',
                        hintStyle: TextStyle(fontSize: 12.5, color: s.textMuted),
                        prefixIcon: Icon(Icons.search, size: 17, color: s.textMuted),
                        isDense: true,
                        filled: true,
                        fillColor: s.bg,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: s.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: s.border),
                        ),
                      ),
                    ),
                  ),
                Divider(height: 1, color: s.border),
                Expanded(
                  child: ListView.builder(
                    itemCount: filtered.length,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemBuilder: (_, idx) {
                      final t = filtered[idx];
                      final isSelected = t.id == selectedTone;
                      final isPlaying = t.id == playingTone;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Material(
                          color: isSelected ? s.accent.withValues(alpha: 0.12) : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              setModalState(() {
                                selectedTone = t.id;
                                playingTone = t.id == 'silent' ? null : t.id;
                              });
                              if (t.id != 'silent') {
                                NotificationService.instance.playChime(tone: t.id);
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? s.accent
                                          : (s.isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      t.id == 'silent'
                                          ? Icons.volume_off_outlined
                                          : (isPlaying ? Icons.graphic_eq : Icons.volume_up_outlined),
                                      size: 16,
                                      color: isSelected ? Colors.white : s.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          t.label,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                            color: isSelected ? s.accent : s.textPrimary,
                                          ),
                                        ),
                                        if (t.sublabel.isNotEmpty) ...[
                                          const SizedBox(height: 1),
                                          Text(
                                            t.sublabel,
                                            style: TextStyle(fontSize: 11.5, color: s.textMuted),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    Icon(Icons.check_circle, size: 18, color: s.accent)
                                  else
                                    Icon(Icons.play_arrow_rounded, size: 18, color: s.textMuted),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Divider(height: 1, color: s.border),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    MediaQuery.of(ctx).padding.bottom + 14,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: ShadButton(
                          label: 'Cancel',
                          variant: ShadButtonVariant.outline,
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ShadButton(
                          label: 'Apply Tone',
                          icon: Icons.check,
                          onPressed: () => Navigator.pop(ctx, selectedTone),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );

  if (applied != null) {
    await state.setAlertTone(applied);
  }
}

class ToneSelectorField extends StatelessWidget {
  final String toneId;
  final VoidCallback onTap;

  const ToneSelectorField({super.key, required this.toneId, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    return FutureBuilder<List<AlertToneOption>>(
      future: NotificationService.instance.listAvailableTones(),
      builder: (context, snapshot) {
        final tones = snapshot.data ?? const <AlertToneOption>[];
        AlertToneOption? match;
        for (final t in tones) {
          if (t.id == toneId) {
            match = t;
            break;
          }
        }
        final label = match?.label ??
            (toneId == 'chime'
                ? 'ProfilEase Chime'
                : toneId == 'silent'
                    ? 'Silent (Banner Only)'
                    : 'Default Phone Notification');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notification Alert Tone',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: s.textPrimary),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                decoration: BoxDecoration(
                  color: s.isDark ? const Color(0xFF0F172A) : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: s.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      toneId == 'silent' ? Icons.volume_off_outlined : Icons.music_note_outlined,
                      size: 17,
                      color: s.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: s.textPrimary),
                      ),
                    ),
                    Text(
                      'Change',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: s.accent),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, size: 18, color: s.accent),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
