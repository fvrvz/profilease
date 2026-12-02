import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';
import '../ui/shadcn_ui.dart';

class AnalyticsScreen extends StatelessWidget {
  final PortalState state;

  const AnalyticsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final appts = state.appointments;
    final pending = appts.where((a) => a.status == 'pending').length;
    final confirmed = appts.where((a) => a.status == 'confirmed').length;
    final completed = appts.where((a) => a.status == 'completed').length;
    final declined = appts.where((a) => a.status == 'declined' || a.status == 'cancelled').length;
    final total = appts.length;
    final activeRate = total > 0 ? (((confirmed + completed) / total) * 100).round() : 0;
    final serviceCount = state.profile?.services.length ?? 0;

    final serviceCounts = <String, int>{};
    final dayCounts = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0};
    for (final a in appts) {
      serviceCounts[a.serviceTitle] = (serviceCounts[a.serviceTitle] ?? 0) + 1;
      final dt = DateTime.tryParse(a.appointmentDate);
      if (dt != null) {
        dayCounts[dt.weekday] = (dayCounts[dt.weekday] ?? 0) + 1;
      }
    }
    final topServices = serviceCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxDayCount = math.max(1, dayCounts.values.fold<int>(0, math.max));

    final statusSegments = [
      _ChartSegment('Confirmed', confirmed, const Color(0xFF0D9488)),
      _ChartSegment('Pending', pending, const Color(0xFFF59E0B)),
      _ChartSegment('Completed', completed, const Color(0xFF10B981)),
      _ChartSegment('Declined', declined, const Color(0xFFEF4444)),
    ];

    final palette = [
      const Color(0xFF2563EB),
      const Color(0xFF0D9488),
      const Color(0xFF8B5CF6),
      const Color(0xFFF59E0B),
      const Color(0xFFEC4899),
    ];

    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return AppPageContainer(
      children: [
        FadeSlideIn(
          index: 0,
          child: Row(
            children: [
              Expanded(
                child: _KpiTile(
                  icon: Icons.event_note_rounded,
                  color: const Color(0xFF2563EB),
                  label: 'Total Bookings',
                  value: '$total',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiTile(
                  icon: Icons.verified_rounded,
                  color: const Color(0xFF0D9488),
                  label: 'Approval Rate',
                  value: '$activeRate%',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        FadeSlideIn(
          index: 1,
          child: Row(
            children: [
              Expanded(
                child: _KpiTile(
                  icon: Icons.medical_services_rounded,
                  color: const Color(0xFF8B5CF6),
                  label: 'Active Services',
                  value: '$serviceCount',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiTile(
                  icon: Icons.pending_actions_rounded,
                  color: const Color(0xFFF59E0B),
                  label: 'Needs Review',
                  value: '$pending',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          index: 2,
          child: ShadCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const ShadIconBox(icon: Icons.bar_chart_rounded, color: Color(0xFF2563EB)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Bookings by Weekday',
                              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: s.textPrimary)),
                          Text('Distribution across Monday – Sunday',
                              style: TextStyle(fontSize: 12, color: s.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 132,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var d = 1; d <= 7; d++)
                        Expanded(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: (dayCounts[d] ?? 0) / maxDayCount),
                            duration: Duration(milliseconds: 450 + d * 60),
                            curve: Curves.easeOutCubic,
                            builder: (ctx, ratio, child) {
                              final count = dayCounts[d] ?? 0;
                              final barColor = palette[(d - 1) % palette.length];
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    '$count',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: count > 0 ? s.textPrimary : s.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    width: 20,
                                    height: math.max(8.0, ratio * 78.0),
                                    decoration: BoxDecoration(
                                      color: count > 0 ? barColor : s.muted,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(dayLabels[d - 1],
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: s.textMuted)),
                                ],
                              );
                            },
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
          index: 3,
          child: ShadCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const ShadIconBox(icon: Icons.pie_chart_outline_rounded, color: Color(0xFF0D9488)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Appointment Status Breakdown',
                              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: s.textPrimary)),
                          Text('Live distribution across $total bookings',
                              style: TextStyle(fontSize: 12, color: s.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    SizedBox(
                      width: 130,
                      height: 130,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (ctx, progress, child) => CustomPaint(
                          painter: _DonutChartPainter(
                            segments: statusSegments,
                            progress: progress,
                            emptyColor: s.border,
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('$total',
                                    style: TextStyle(
                                        fontSize: 22, fontWeight: FontWeight.w800, color: s.textPrimary)),
                                Text('Total', style: TextStyle(fontSize: 11, color: s.textMuted)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final seg in statusSegments)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(color: seg.color, shape: BoxShape.circle),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: Text(seg.label,
                                          style: TextStyle(fontSize: 13, color: s.textSecondary))),
                                  Text('${seg.count}',
                                      style: TextStyle(fontWeight: FontWeight.w700, color: s.textPrimary)),
                                ],
                              ),
                            ),
                        ],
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
          index: 4,
          child: ShadCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const ShadIconBox(icon: Icons.trending_up_rounded, color: Color(0xFF8B5CF6)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Bookings by Service',
                              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: s.textPrimary)),
                          Text('Most requested services', style: TextStyle(fontSize: 12, color: s.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (topServices.isEmpty)
                  Text('Bookings will appear here as clients schedule slots.',
                      style: TextStyle(fontSize: 13, color: s.textMuted))
                else
                  for (var i = 0; i < topServices.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: total > 0 ? topServices[i].value / total : 0),
                        duration: Duration(milliseconds: 500 + i * 90),
                        curve: Curves.easeOutCubic,
                        builder: (ctx, ratio, child) {
                          final barColor = palette[i % palette.length];
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      topServices[i].key,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 13, fontWeight: FontWeight.w600, color: s.textPrimary),
                                    ),
                                  ),
                                  Text('${topServices[i].value}',
                                      style: TextStyle(fontWeight: FontWeight.w700, color: barColor)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: 8,
                                  backgroundColor: barColor.withValues(alpha: 0.14),
                                  valueColor: AlwaysStoppedAnimation(barColor),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _KpiTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    return ShadCard(
      padding: const EdgeInsets.all(14),
      gradientTint: true,
      child: Row(
        children: [
          ShadIconBox(icon: icon, color: color, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: s.textPrimary)),
                Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: s.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartSegment {
  final String label;
  final int count;
  final Color color;

  const _ChartSegment(this.label, this.count, this.color);
}

class _DonutChartPainter extends CustomPainter {
  final List<_ChartSegment> segments;
  final double progress;
  final Color emptyColor;

  _DonutChartPainter({
    required this.segments,
    required this.progress,
    required this.emptyColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold<int>(0, (sum, s) => sum + s.count);
    final rect = Offset.zero & size;
    const stroke = 18.0;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    if (total == 0) {
      paint.color = emptyColor;
      canvas.drawArc(rect.deflate(stroke / 2), 0, math.pi * 2, false, paint);
      return;
    }

    var startAngle = -math.pi / 2;
    for (final seg in segments) {
      if (seg.count <= 0) continue;
      final sweep = (seg.count / total) * math.pi * 2 * progress;
      paint.color = seg.color;
      canvas.drawArc(rect.deflate(stroke / 2), startAngle, math.max(0.05, sweep - 0.06), false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter old) =>
      old.progress != progress || old.segments != segments;
}
