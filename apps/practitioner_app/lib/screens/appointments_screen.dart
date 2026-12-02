import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/practitioner_models.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';
import '../ui/format_helpers.dart';
import '../ui/shadcn_ui.dart';

class AppointmentsScreen extends StatefulWidget {
  final PortalState state;

  const AppointmentsScreen({super.key, required this.state});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  String _filter = 'all';

  Future<void> _setStatus(AppointmentItem appt, String status) async {
    try {
      await widget.state.updateAppointmentStatus(appt.id, status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Appointment marked as $status.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Color _statusColor(String status, ShadThemeData s) {
    switch (status) {
      case 'confirmed':
        return s.accent;
      case 'completed':
        return s.success;
      case 'declined':
      case 'cancelled':
        return s.danger;
      default:
        return s.warning;
    }
  }

  ShadBadgeTone _toneForStatus(String status) {
    switch (status) {
      case 'confirmed':
        return ShadBadgeTone.accent;
      case 'completed':
        return ShadBadgeTone.success;
      case 'declined':
      case 'cancelled':
        return ShadBadgeTone.danger;
      default:
        return ShadBadgeTone.warning;
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'C';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final p = widget.state.profile;
    final all = widget.state.appointments;
    final pendingCount = all.where((a) => a.status == 'pending').length;
    final confirmedCount = all.where((a) => a.status == 'confirmed').length;
    final completedCount = all.where((a) => a.status == 'completed').length;
    final filtered = _filter == 'all' ? all : all.where((a) => a.status == _filter).toList();
    final banner = widget.state.latestNewAppointment;

    return RefreshIndicator(
      onRefresh: () => widget.state.refreshAppointments(notifyNew: true),
      child: AppPageContainer(
        children: [
          if (banner != null)
            FadeSlideIn(
              index: 0,
              child: Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: s.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: s.accent.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    ShadIconBox(icon: Icons.notifications_active_rounded, color: s.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'New Booking: ${banner.clientName}',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: s.textPrimary),
                          ),
                          Text(
                            '${banner.serviceTitle} • ${banner.appointmentDate} at ${banner.appointmentTime}',
                            style: TextStyle(fontSize: 12, color: s.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, size: 18, color: s.textMuted),
                      onPressed: widget.state.dismissBanner,
                    ),
                  ],
                ),
              ),
            ),

          // Hero Summary Banner
          FadeSlideIn(
            index: 0,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [s.accent, Color.lerp(s.accent, Colors.black, 0.18)!],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: s.accent.withValues(alpha: 0.22),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -28,
                      top: -28,
                      child: Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Overview • ${p?.name.split(' ').first ?? 'Schedule'}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white.withValues(alpha: 0.85),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      pendingCount > 0
                                          ? '$pendingCount pending request${pendingCount > 1 ? 's' : ''} to review'
                                          : 'All caught up on requests',
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.circle, size: 7, color: Color(0xFF6EE7B7)),
                                    SizedBox(width: 5),
                                    Text('Live',
                                        style: TextStyle(
                                            fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              _HeroMetric(label: 'Pending', value: '$pendingCount'),
                              const SizedBox(width: 8),
                              _HeroMetric(label: 'Confirmed', value: '$confirmedCount'),
                              const SizedBox(width: 8),
                              _HeroMetric(label: 'Completed', value: '$completedCount'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),
          ShadSegmentedTabs<String>(
            selected: _filter,
            onChanged: (v) => setState(() => _filter = v),
            items: const [
              ('all', 'All'),
              ('pending', 'Pending'),
              ('confirmed', 'Confirmed'),
              ('completed', 'Completed'),
              ('declined', 'Declined'),
            ],
          ),
          const SizedBox(height: 14),

          if (filtered.isEmpty)
            ShadCard(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  ShadIconBox(icon: Icons.event_available_outlined, size: 46, color: s.textMuted),
                  const SizedBox(height: 12),
                  Text('No appointments here yet',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: s.textPrimary)),
                  const SizedBox(height: 4),
                  Text('New client bookings will appear here automatically.',
                      style: TextStyle(fontSize: 12.5, color: s.textMuted)),
                ],
              ),
            )
          else
            for (var i = 0; i < filtered.length; i++)
              FadeSlideIn(
                index: i + 1,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: s.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: s.border),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: 4,
                          decoration: BoxDecoration(
                            color: _statusColor(filtered[i].status, s),
                            borderRadius: const BorderRadius.horizontal(left: Radius.circular(14)),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(15),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: _statusColor(filtered[i].status, s).withValues(alpha: 0.12),
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        _initials(filtered[i].clientName),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: _statusColor(filtered[i].status, s),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 11),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            filtered[i].clientName,
                                            style: TextStyle(
                                                fontSize: 14.5, fontWeight: FontWeight.w700, color: s.textPrimary),
                                          ),
                                          Text(
                                            filtered[i].serviceTitle,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 12.5, fontWeight: FontWeight.w600, color: s.accent),
                                          ),
                                        ],
                                      ),
                                    ),
                                    ShadBadge(
                                      text: filtered[i].status.toUpperCase(),
                                      tone: _toneForStatus(filtered[i].status),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 11),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: s.muted,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.calendar_today_outlined, size: 13, color: s.textSecondary),
                                      const SizedBox(width: 6),
                                      Text(
                                        formatDisplayDate(filtered[i].appointmentDate, widget.state.dateFormat),
                                        style: TextStyle(
                                            fontSize: 12, fontWeight: FontWeight.w600, color: s.textPrimary),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 6),
                                        child: Text('•', style: TextStyle(color: s.textMuted)),
                                      ),
                                      Icon(Icons.access_time_rounded, size: 13.5, color: s.textSecondary),
                                      const SizedBox(width: 4),
                                      Text(
                                        formatDisplayTime(filtered[i].appointmentTime, widget.state.timeFormat),
                                        style: TextStyle(
                                            fontSize: 12, fontWeight: FontWeight.w600, color: s.textPrimary),
                                      ),
                                    ],
                                  ),
                                ),
                                if (filtered[i].notes.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    filtered[i].notes,
                                    style: TextStyle(fontSize: 12.5, color: s.textSecondary, height: 1.35),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Divider(height: 1, color: s.border),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (filtered[i].status == 'pending') ...[
                                      ShadButton(
                                        label: 'Confirm',
                                        icon: Icons.check_rounded,
                                        compact: true,
                                        onPressed:
                                            widget.state.isBusy ? null : () => _setStatus(filtered[i], 'confirmed'),
                                      ),
                                      ShadButton(
                                        label: 'Decline',
                                        icon: Icons.close_rounded,
                                        variant: ShadButtonVariant.outline,
                                        compact: true,
                                        onPressed:
                                            widget.state.isBusy ? null : () => _setStatus(filtered[i], 'declined'),
                                      ),
                                    ],
                                    if (filtered[i].status == 'confirmed')
                                      ShadButton(
                                        label: 'Complete',
                                        icon: Icons.task_alt_rounded,
                                        variant: ShadButtonVariant.secondary,
                                        compact: true,
                                        onPressed:
                                            widget.state.isBusy ? null : () => _setStatus(filtered[i], 'completed'),
                                      ),
                                    if (filtered[i].clientPhone.isNotEmpty)
                                      ShadButton(
                                        label: 'Call',
                                        icon: Icons.call_outlined,
                                        variant: ShadButtonVariant.outline,
                                        compact: true,
                                        onPressed: () => _launch('tel:${filtered[i].clientPhone}'),
                                      ),
                                    if (filtered[i].clientEmail.isNotEmpty)
                                      ShadButton(
                                        label: 'Email',
                                        icon: Icons.email_outlined,
                                        variant: ShadButtonVariant.outline,
                                        compact: true,
                                        onPressed: () => _launch('mailto:${filtered[i].clientEmail}'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final String label;
  final String value;

  const _HeroMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
            Text(label,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.85))),
          ],
        ),
      ),
    );
  }
}
