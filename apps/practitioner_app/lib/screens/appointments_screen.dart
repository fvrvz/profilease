import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/practitioner_models.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';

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

  Color _statusColor(String status, ColorScheme cs) {
    switch (status) {
      case 'confirmed':
        return Colors.teal;
      case 'completed':
        return Colors.green;
      case 'declined':
      case 'cancelled':
        return cs.error;
      default:
        return Colors.amber.shade800;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final all = widget.state.appointments;
    final pendingCount = all.where((a) => a.status == 'pending').length;
    final confirmedCount = all.where((a) => a.status == 'confirmed').length;
    final filtered = _filter == 'all' ? all : all.where((a) => a.status == _filter).toList();
    final banner = widget.state.latestNewAppointment;

    return RefreshIndicator(
      onRefresh: () => widget.state.refreshAppointments(notifyNew: true),
      child: AppPageContainer(
        children: [
          if (banner != null)
            Card(
              color: cs.primaryContainer,
              margin: const EdgeInsets.only(bottom: 14),
              child: ListTile(
                leading: Icon(Icons.notifications_active_rounded, color: cs.onPrimaryContainer),
                title: Text(
                  'New Appointment: ${banner.clientName}',
                  style: TextStyle(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer),
                ),
                subtitle: Text(
                  '${banner.serviceTitle} • ${banner.appointmentDate} at ${banner.appointmentTime}',
                  style: TextStyle(color: cs.onPrimaryContainer),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: widget.state.dismissBanner,
                ),
              ),
            ),
          Row(
            children: [
              _StatCard(label: 'Pending', value: '$pendingCount', color: Colors.amber.shade800),
              const SizedBox(width: 10),
              _StatCard(label: 'Confirmed', value: '$confirmedCount', color: Colors.teal),
              const SizedBox(width: 10),
              _StatCard(label: 'Total', value: '${all.length}', color: cs.primary),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in const [
                  ('all', 'All'),
                  ('pending', 'Pending'),
                  ('confirmed', 'Confirmed'),
                  ('completed', 'Completed'),
                  ('declined', 'Declined'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(item.$2),
                      selected: _filter == item.$1,
                      onSelected: (_) => setState(() => _filter = item.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: cs.outlineVariant),
              ),
              child: const Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  children: [
                    Icon(Icons.event_note_outlined, size: 40, color: Colors.grey),
                    SizedBox(height: 10),
                    Text('No appointments match this filter yet.'),
                  ],
                ),
              ),
            )
          else
            for (final appt in filtered)
              Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: cs.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              appt.clientName,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _statusColor(appt.status, cs).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              appt.status.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _statusColor(appt.status, cs),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        appt.serviceTitle,
                        style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.calendar_today_outlined, size: 14, color: cs.onSurfaceVariant),
                          const SizedBox(width: 6),
                          Text('${appt.appointmentDate} at ${appt.appointmentTime}'),
                        ],
                      ),
                      if (appt.notes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          appt.notes,
                          style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (appt.status == 'pending') ...[
                            FilledButton.icon(
                              onPressed: widget.state.isBusy ? null : () => _setStatus(appt, 'confirmed'),
                              icon: const Icon(Icons.check_rounded, size: 16),
                              label: const Text('Confirm'),
                            ),
                            OutlinedButton.icon(
                              onPressed: widget.state.isBusy ? null : () => _setStatus(appt, 'declined'),
                              icon: const Icon(Icons.close_rounded, size: 16),
                              label: const Text('Decline'),
                            ),
                          ],
                          if (appt.status == 'confirmed')
                            FilledButton.tonalIcon(
                              onPressed: widget.state.isBusy ? null : () => _setStatus(appt, 'completed'),
                              icon: const Icon(Icons.task_alt_rounded, size: 16),
                              label: const Text('Mark Completed'),
                            ),
                          if (appt.clientPhone.isNotEmpty)
                            IconButton.outlined(
                              tooltip: 'Call ${appt.clientPhone}',
                              onPressed: () => _launch('tel:${appt.clientPhone}'),
                              icon: const Icon(Icons.call_outlined, size: 18),
                            ),
                          if (appt.clientEmail.isNotEmpty)
                            IconButton.outlined(
                              tooltip: 'Email ${appt.clientEmail}',
                              onPressed: () => _launch('mailto:${appt.clientEmail}'),
                              icon: const Icon(Icons.email_outlined, size: 18),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
