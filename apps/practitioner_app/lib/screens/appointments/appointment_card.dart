import 'package:flutter/material.dart';
import '../../models/practitioner_models.dart';
import '../../ui/format_helpers.dart';
import '../../ui/shadcn_ui.dart';

class AppointmentCard extends StatelessWidget {
  final AppointmentItem item;
  final String dateFormat;
  final String timeFormat;
  final bool isBusy;
  final void Function(String status) onSetStatus;
  final void Function(String uri) onLaunchUri;

  const AppointmentCard({
    super.key,
    required this.item,
    required this.dateFormat,
    required this.timeFormat,
    required this.isBusy,
    required this.onSetStatus,
    required this.onLaunchUri,
  });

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

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'C';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final statusColor = _statusColor(item.status, s);

    return ShadCard(
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: statusColor,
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
                            color: statusColor.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _initials(item.clientName),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: statusColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.clientName,
                                style: TextStyle(
                                    fontSize: 14.5, fontWeight: FontWeight.w700, color: s.textPrimary),
                              ),
                              Text(
                                item.serviceTitle,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 12.5, fontWeight: FontWeight.w600, color: s.accent),
                              ),
                            ],
                          ),
                        ),
                        ShadBadge(
                          text: item.status.toUpperCase(),
                          tone: _toneForStatus(item.status),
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
                            formatDisplayDate(item.appointmentDate, dateFormat),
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
                            formatDisplayTime(item.appointmentTime, timeFormat),
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600, color: s.textPrimary),
                          ),
                        ],
                      ),
                    ),
                    if (item.notes.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        item.notes,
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
                        if (item.status == 'pending') ...[
                          ShadButton(
                            label: 'Confirm',
                            icon: Icons.check_rounded,
                            compact: true,
                            onPressed: isBusy ? null : () => onSetStatus('confirmed'),
                          ),
                          ShadButton(
                            label: 'Decline',
                            icon: Icons.close_rounded,
                            variant: ShadButtonVariant.outline,
                            compact: true,
                            onPressed: isBusy ? null : () => onSetStatus('declined'),
                          ),
                        ],
                        if (item.status == 'confirmed')
                          ShadButton(
                            label: 'Complete',
                            icon: Icons.task_alt_rounded,
                            variant: ShadButtonVariant.secondary,
                            compact: true,
                            onPressed: isBusy ? null : () => onSetStatus('completed'),
                          ),
                        if (item.clientPhone.isNotEmpty)
                          ShadButton(
                            label: 'Call',
                            icon: Icons.call_outlined,
                            variant: ShadButtonVariant.outline,
                            compact: true,
                            onPressed: () => onLaunchUri('tel:${item.clientPhone}'),
                          ),
                        if (item.clientEmail.isNotEmpty)
                          ShadButton(
                            label: 'Email',
                            icon: Icons.email_outlined,
                            variant: ShadButtonVariant.outline,
                            compact: true,
                            onPressed: () => onLaunchUri('mailto:${item.clientEmail}'),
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
    );
  }
}
