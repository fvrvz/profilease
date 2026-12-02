import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/notification_service.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';
import '../ui/shadcn_ui.dart';
import 'gallery_profile_screen.dart';
import 'studio_settings_screen.dart';

class AccountHubScreen extends StatelessWidget {
  final PortalState state;

  const AccountHubScreen({super.key, required this.state});

  Future<void> _openLivePortfolio(BuildContext context) async {
    final p = state.profile;
    if (p == null) return;
    final cleanBase =
        state.baseUrl.endsWith('/') ? state.baseUrl.substring(0, state.baseUrl.length - 1) : state.baseUrl;
    final url = p.customDomain != null && p.customDomain!.isNotEmpty
        ? 'https://${p.customDomain}'
        : '$cleanBase/@${p.slug}';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openWebPlan(BuildContext context) async {
    final cleanBase =
        state.baseUrl.endsWith('/') ? state.baseUrl.substring(0, state.baseUrl.length - 1) : state.baseUrl;
    final uri = Uri.parse('$cleanBase/portal/plan');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _changePassword(BuildContext context) async {
    final curCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShadInput(label: 'Current Password', controller: curCtrl, obscureText: true),
            const SizedBox(height: 12),
            ShadInput(label: 'New Password', controller: newCtrl, obscureText: true),
          ],
        ),
        actions: [
          ShadButton(
            label: 'Cancel',
            variant: ShadButtonVariant.outline,
            compact: true,
            onPressed: () => Navigator.pop(ctx, false),
          ),
          ShadButton(
            label: 'Update',
            compact: true,
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    final cur = curCtrl.text;
    final next = newCtrl.text;
    curCtrl.dispose();
    newCtrl.dispose();

    if (ok != true || cur.isEmpty || next.isEmpty || state.profile == null) return;
    try {
      await state.api.changePassword(
        profileId: state.profile!.id,
        currentPassword: cur,
        newPassword: next,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password updated!')));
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
        final initials = (p?.name.isNotEmpty ?? false) ? p!.name[0].toUpperCase() : 'P';

        return Scaffold(
          appBar: AppBar(
            title: Text('Profile & Studio',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: s.textPrimary)),
          ),
          body: AppPageContainer(
            children: [
              FadeSlideIn(
                index: 0,
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [s.accent, Color.lerp(s.accent, Colors.black, 0.18)!],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.2),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
                          image: (p?.avatarUrl.isNotEmpty ?? false)
                              ? DecorationImage(image: NetworkImage(p!.avatarUrl), fit: BoxFit.cover)
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: (p?.avatarUrl.isEmpty ?? true)
                            ? Text(initials,
                                style: const TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white))
                            : null,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p?.name ?? 'Practitioner',
                                style: const TextStyle(
                                    fontSize: 16.5, fontWeight: FontWeight.w800, color: Colors.white)),
                            const SizedBox(height: 2),
                            Text(p?.email ?? '',
                                style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.85))),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${(p?.plan ?? 'basic').toUpperCase()} PLAN',
                                style: const TextStyle(
                                    fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(
                index: 1,
                child: ShadCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _MenuRow(
                        icon: Icons.person_outline,
                        color: const Color(0xFF2563EB),
                        title: 'Edit Profile & Work Gallery',
                        subtitle: 'Bio, location, contact info, and portfolio photos',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => Scaffold(
                              appBar: AppBar(
                                title: Text('Profile & Gallery',
                                    style: TextStyle(
                                        fontSize: 16, fontWeight: FontWeight.w700, color: s.textPrimary)),
                              ),
                              body: GalleryProfileScreen(state: state),
                            ),
                          ),
                        ),
                      ),
                      Divider(height: 1, color: s.border),
                      _MenuRow(
                        icon: Icons.palette_outlined,
                        color: const Color(0xFF8B5CF6),
                        title: 'Theme, Region & Formats',
                        subtitle: 'Brand color, dark mode, currency, time & date format',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => StudioSettingsScreen(state: state)),
                        ),
                      ),
                      Divider(height: 1, color: s.border),
                      _MenuRow(
                        icon: Icons.open_in_new,
                        color: const Color(0xFF0D9488),
                        title: 'View Live Portfolio',
                        subtitle: p != null ? '/@${p.slug}' : '',
                        onTap: () => _openLivePortfolio(context),
                      ),
                      Divider(height: 1, color: s.border),
                      _MenuRow(
                        icon: Icons.workspace_premium_outlined,
                        color: const Color(0xFFEC4899),
                        title: 'Plan & Billing',
                        subtitle: 'Current: ${(p?.plan ?? 'basic').toUpperCase()} • Manage or upgrade on web',
                        onTap: () => _openWebPlan(context),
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
                      ShadSwitchRow(
                        title: 'Sound on New Booking',
                        subtitle: 'Plays selected alert tone when a booking arrives.',
                        value: state.soundEnabled,
                        onChanged: state.setSoundEnabled,
                      ),
                      const SizedBox(height: 14),
                      FutureBuilder<List<AlertToneOption>>(
                        future: NotificationService.instance.listAvailableTones(),
                        builder: (context, snapshot) {
                          final tones = snapshot.data ??
                              const [
                                AlertToneOption(
                                  id: 'native',
                                  label: 'Default Phone Notification',
                                  sublabel: 'System default alert tone',
                                ),
                                AlertToneOption(
                                  id: 'chime',
                                  label: 'ProfilEase Chime',
                                  sublabel: 'Built-in 3-note harmonic chime',
                                ),
                                AlertToneOption(
                                  id: 'silent',
                                  label: 'Silent (Banner Only)',
                                  sublabel: 'Visual notification without audio',
                                ),
                              ];
                          final opts = [
                            for (final t in tones)
                              ShadSelectOption<String>(
                                value: t.id,
                                label: t.label,
                                sublabel: t.sublabel,
                              ),
                          ];
                          final selected = opts.any((o) => o.value == state.alertTone) ? state.alertTone : 'native';
                          return ShadSelect<String>(
                            label: 'Notification Alert Tone',
                            value: selected,
                            searchable: opts.length > 5,
                            options: opts,
                            onChanged: (tone) async {
                              await state.setAlertTone(tone);
                              if (tone != 'silent') {
                                await NotificationService.instance.playChime(tone: tone);
                              }
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      ShadButton(
                        label: 'Test Notification & Tone',
                        icon: Icons.notifications_active_outlined,
                        variant: ShadButtonVariant.outline,
                        fullWidth: true,
                        onPressed: () async {
                          await NotificationService.instance.sendTestAlert(tone: state.alertTone);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Test notification & alert tone triggered!')),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(
                index: 3,
                child: ShadCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _MenuRow(
                        icon: Icons.lock_reset_outlined,
                        color: const Color(0xFFF59E0B),
                        title: 'Change Password',
                        onTap: () => _changePassword(context),
                      ),
                      Divider(height: 1, color: s.border),
                      _MenuRow(
                        icon: Icons.logout,
                        color: s.danger,
                        title: 'Sign Out',
                        isDestructive: true,
                        onTap: () async {
                          Navigator.of(context).pop();
                          await state.logout();
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Text(
                  'ProfilEase Desk • v${state.appVersion}',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: s.textMuted),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final bool isDestructive;
  final VoidCallback onTap;

  const _MenuRow({
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.isDestructive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final fg = isDestructive ? s.danger : s.textPrimary;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            ShadIconBox(icon: icon, color: color, size: 36),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: fg)),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: TextStyle(fontSize: 12, color: s.textMuted)),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: s.textMuted),
          ],
        ),
      ),
    );
  }
}
