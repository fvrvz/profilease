import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';

class AnalyticsScreen extends StatelessWidget {
  final PortalState state;

  const AnalyticsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final appts = state.appointments;
    final pending = appts.where((a) => a.status == 'pending').length;
    final confirmed = appts.where((a) => a.status == 'confirmed').length;
    final completed = appts.where((a) => a.status == 'completed').length;
    final declined = appts.where((a) => a.status == 'declined' || a.status == 'cancelled').length;
    final total = appts.length;

    final serviceCounts = <String, int>{};
    for (final a in appts) {
      serviceCounts[a.serviceTitle] = (serviceCounts[a.serviceTitle] ?? 0) + 1;
    }
    final topServices = serviceCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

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

    return AppPageContainer(
      children: [
        FadeSlideIn(
          index: 0,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Appointment Status Breakdown',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('Live distribution across $total bookings',
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      SizedBox(
                        width: 140,
                        height: 140,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          builder: (ctx, progress, child) => CustomPaint(
                            painter: _DonutChartPainter(
                              segments: statusSegments,
                              progress: progress,
                              emptyColor: cs.outlineVariant.withValues(alpha: 0.4),
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('$total', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                                  Text('Total', style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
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
                                    Expanded(child: Text(seg.label, style: const TextStyle(fontSize: 13))),
                                    Text('${seg.count}', style: const TextStyle(fontWeight: FontWeight.w700)),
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
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          index: 1,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bookings by Service',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('Most requested services', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                  const SizedBox(height: 16),
                  if (topServices.isEmpty)
                    Text('Bookings will appear here as clients schedule slots.',
                        style: TextStyle(color: cs.onSurfaceVariant))
                  else
                    for (var i = 0; i < topServices.length; i++) ...[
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
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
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
                ],
              ),
            ),
          ),
        ),
      ],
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
