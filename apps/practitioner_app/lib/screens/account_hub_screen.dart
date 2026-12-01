import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/notification_service.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';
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

  Future<void> _changePassword(BuildContext context) async {
    final curCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: curCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current Password'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New Password'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Update')),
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
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = state.profile;
        final initials = (p?.name.isNotEmpty ?? false) ? p!.name[0].toUpperCase() : 'P';

        return Scaffold(
          appBar: AppBar(
            title: const Text('Profile & Studio', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          body: AppPageContainer(
            children: [
              FadeSlideIn(
                index: 0,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: cs.primary.withValues(alpha: 0.14),
                          backgroundImage:
                              (p?.avatarUrl.isNotEmpty ?? false) ? NetworkImage(p!.avatarUrl) : null,
                          child: (p?.avatarUrl.isEmpty ?? true)
                              ? Text(initials, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: cs.primary))
                              : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p?.name ?? 'Practitioner',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(p?.email ?? '', style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  color: cs.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${(p?.plan ?? 'basic').toUpperCase()} PLAN',
                                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: cs.primary),
                                ),
                              ),
                            ],
                          ),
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
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(Icons.person_outline, color: cs.primary),
                        title: const Text('Edit Profile & Work Gallery', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: const Text('Bio, location, contact info, and portfolio photos'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => Scaffold(
                              appBar: AppBar(
                                title: const Text('Profile & Gallery',
                                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                              ),
                              body: GalleryProfileScreen(state: state),
                            ),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(Icons.palette_outlined, color: cs.primary),
                        title: const Text('Theme & Appearance', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: const Text('Brand accent color and Light / Dark mode'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => StudioSettingsScreen(state: state),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(Icons.open_in_new, color: cs.primary),
                        title: const Text('View Live Portfolio', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(p != null ? '/@${p.slug}' : ''),
                        onTap: () => _openLivePortfolio(context),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(
                index: 2,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Notifications & Sound',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        const SizedBox(height: 6),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Chime Sound on New Booking'),
                          subtitle: const Text('Plays chime & sends notification when a booking arrives.'),
                          value: state.soundEnabled,
                          onChanged: state.setSoundEnabled,
                        ),
                        const SizedBox(height: 6),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await NotificationService.instance.sendTestAlert();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Test notification & chime triggered!')),
                              );
                            }
                          },
                          icon: const Icon(Icons.notifications_active_outlined, size: 18),
                          label: const Text('Test Notification & Chime'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(
                index: 3,
                child: Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.lock_reset_outlined),
                        title: const Text('Change Password'),
                        onTap: () => _changePassword(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(Icons.logout, color: cs.error),
                        title: Text('Sign Out', style: TextStyle(color: cs.error, fontWeight: FontWeight.w600)),
                        onTap: () async {
                          Navigator.of(context).pop();
                          await state.logout();
                        },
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
