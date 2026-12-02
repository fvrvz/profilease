import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/background_monitor_service.dart';
import '../services/notification_service.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';
import '../ui/shadcn_ui.dart';
import 'account/change_password_sheet.dart';
import 'account/tone_picker_sheet.dart';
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

  Future<void> _changePassword(BuildContext context) => showChangePasswordSheet(context, state);

  Future<void> _openTonePicker(BuildContext context) => showTonePickerSheet(context, state);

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
                    color: s.accent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
                        ),
                        child: ShadAvatar(
                          imageUrl: p?.avatarUrl,
                          initials: initials,
                          size: 52,
                        ),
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
                      ToneSelectorField(
                        toneId: state.alertTone,
                        onTap: () => _openTonePicker(context),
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
                      const SizedBox(height: 12),
                      _BackgroundPermissionTile(),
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

class _BackgroundPermissionTile extends StatefulWidget {
  @override
  State<_BackgroundPermissionTile> createState() => _BackgroundPermissionTileState();
}

class _BackgroundPermissionTileState extends State<_BackgroundPermissionTile> {
  bool? _unrestricted;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final ok = await BackgroundMonitorService.isIgnoringBatteryOptimizations();
    if (mounted) setState(() => _unrestricted = ok);
  }

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final isOk = _unrestricted ?? true;
    return InkWell(
      onTap: () async {
        await BackgroundMonitorService.requestIgnoreBatteryOptimizations();
        await Future.delayed(const Duration(milliseconds: 600));
        await _check();
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isOk ? s.success.withValues(alpha: 0.08) : s.warning.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isOk ? s.success.withValues(alpha: 0.25) : s.warning.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(
              isOk ? Icons.verified_user_outlined : Icons.battery_alert_outlined,
              size: 18,
              color: isOk ? s.success : s.warning,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isOk ? 'Background Running Allowed' : 'Allow Background Running',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: s.textPrimary),
                  ),
                  Text(
                    isOk
                        ? 'Live booking alerts stay active even when minimized.'
                        : 'Tap to disable battery restrictions for instant alerts.',
                    style: TextStyle(fontSize: 11, color: s.textMuted),
                  ),
                ],
              ),
            ),
            if (!isOk) Icon(Icons.chevron_right_rounded, size: 18, color: s.warning),
          ],
        ),
      ),
    );
  }
}
