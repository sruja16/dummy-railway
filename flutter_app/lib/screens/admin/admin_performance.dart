import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminPerformance extends StatelessWidget {
  const AdminPerformance({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Staff Performance'), actions: [IconButton(icon: const Icon(Icons.settings), onPressed: () => Navigator.of(context).pushNamed('/settings'))]),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _loadComplaints(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final complaints = snap.data!;
            final departments = ['Technical', 'Cleaning', 'Infrastructure', 'Safety', 'Misconduct', 'Other'];
            // compute overall totals
            final overallResolved = complaints.where((m) => (m['status'] ?? '') == 'resolved').length;
            final overallInProgress = complaints.where((m) => (m['status'] ?? '') == 'in-progress').length;
            final overallOpen = complaints.where((m) => (m['status'] ?? '') == 'open').length;

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  // Overall status donuts
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      SingleDonut(label: 'Resolved', value: overallResolved, total: overallResolved + overallInProgress + overallOpen, color: Colors.green),
                      SingleDonut(label: 'In-Progress', value: overallInProgress, total: overallResolved + overallInProgress + overallOpen, color: Colors.orange),
                      SingleDonut(label: 'Open', value: overallOpen, total: overallResolved + overallInProgress + overallOpen, color: Colors.red),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Department-wise charts for each status
                  StatusByDeptCharts(complaints: complaints, departments: departments),
                  const SizedBox(height: 12),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: departments.length,
                    itemBuilder: (context, i) {
                final dept = departments[i];
                final deptComplaints = complaints.where((m) => (m['category'] ?? '') == dept).toList();
                final total = deptComplaints.length;
                final resolved = deptComplaints.where((m) => (m['status'] ?? '') == 'resolved').length;
                final open = deptComplaints.where((m) => (m['status'] ?? '') == 'open').length;
                final inProgress = deptComplaints.where((m) => (m['status'] ?? '') == 'in-progress').length;
                // Give full credit for resolved, partial credit for in-progress
                const double inProgressWeight = 0.5; // adjust this to change how much in-progress counts
                final score = (resolved * 1.0) + (inProgress * inProgressWeight);
                final percent = total == 0 ? 0 : ((score / total) * 100).round();
                Color pctColor() {
                  if (percent >= 75) return Colors.green;
                  if (percent >= 40) return Colors.orange;
                  return Colors.red;
                }
                return ListTile(
                  leading: SizedBox(
                    width: 56,
                    height: 56,
                    child: PieDonut(
                      resolved: resolved,
                      inProgress: inProgress,
                      open: open,
                    ),
                  ),
                  title: Text(dept),
                  subtitle: Text('Resolved: $resolved • In-Progress: $inProgress • Open: $open • Total: $total'),
                  trailing: Chip(label: Text('$percent%'), backgroundColor: pctColor(), labelStyle: const TextStyle(color: Colors.white)),
                );
                },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _loadComplaints() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('complaints') ?? <String>[];
    final list = raw.map<Map<String, dynamic>>((e) {
      try {
        return json.decode(e) as Map<String, dynamic>;
      } catch (_) {
        return <String, dynamic>{};
      }
    }).where((m) => m.isNotEmpty).toList();
    return list;
  }

}

class PieDonut extends StatelessWidget {
  final int resolved;
  final int inProgress;
  final int open;
  final double size;
  const PieDonut({Key? key, required this.resolved, required this.inProgress, required this.open, this.size = 56}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final total = (resolved + inProgress + open).toDouble();
    return Stack(alignment: Alignment.center, children: [
      SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _PiePainter(resolved: resolved.toDouble(), inProgress: inProgress.toDouble(), open: open.toDouble()),
        ),
      ),
      Positioned.fill(child: Center(child: Text(total == 0 ? '0%' : '${((resolved + inProgress * 0.5) / (total) * 100).round()}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)))),
    ]);
  }
}

class _PiePainter extends CustomPainter {
  final double resolved;
  final double inProgress;
  final double open;
  _PiePainter({required this.resolved, required this.inProgress, required this.open});

  @override
  void paint(Canvas canvas, Size size) {
    final total = resolved + inProgress + open;
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = math.min(size.width, size.height) / 2;
    final stroke = radius * 0.5; // donut thickness
    final paintBg = Paint()..color = Colors.grey.shade200..style = PaintingStyle.stroke..strokeWidth = stroke;
    canvas.drawCircle(center, radius - stroke / 2, paintBg);

    if (total <= 0) return;

    double start = -math.pi / 2;
    void drawArc(double value, Color color) {
      if (value <= 0) return;
      final sweep = (value / total) * 2 * math.pi;
      final paint = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = stroke..strokeCap = StrokeCap.butt;
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius - stroke / 2), start, sweep, false, paint);
      start += sweep;
    }

    drawArc(resolved, Colors.green);
    drawArc(inProgress, Colors.orange);
    drawArc(open, Colors.red);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class SingleDonut extends StatelessWidget {
  final String label;
  final int value;
  final int total;
  final Color color;
  final double size;
  const SingleDonut({Key? key, required this.label, required this.value, required this.total, required this.color, this.size = 80}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : (value / total);
    final percentText = total == 0 ? '0%' : '${(pct * 100).round()}%';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _SingleDonutPainter(pct: pct, color: color)),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 4),
        Text(percentText, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class _SingleDonutPainter extends CustomPainter {
  final double pct;
  final Color color;
  _SingleDonutPainter({required this.pct, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = math.min(size.width, size.height) / 2;
    final stroke = radius * 0.4;
    final bgPaint = Paint()..color = Colors.grey.shade200..style = PaintingStyle.stroke..strokeWidth = stroke;
    canvas.drawCircle(center, radius - stroke / 2, bgPaint);
    if (pct <= 0) return;
    final sweep = pct * 2 * math.pi;
    final paint = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = stroke..strokeCap = StrokeCap.round;
    final start = -math.pi / 2;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius - stroke / 2), start, sweep, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class StatusByDeptCharts extends StatelessWidget {
  final List<Map<String, dynamic>> complaints;
  final List<String> departments;
  const StatusByDeptCharts({Key? key, required this.complaints, required this.departments}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // For each department compute percentages for each status
    final List<Map<String, dynamic>> stats = departments.map((d) {
      final dept = complaints.where((m) => (m['category'] ?? '') == d).toList();
      final total = dept.length;
      final resolved = dept.where((m) => (m['status'] ?? '') == 'resolved').length;
      final inProgress = dept.where((m) => (m['status'] ?? '') == 'in-progress').length;
      final open = dept.where((m) => (m['status'] ?? '') == 'open').length;
      final resolvedPct = total == 0 ? 0 : (resolved / total * 100).round();
      final inProgressPct = total == 0 ? 0 : (inProgress / total * 100).round();
      final openPct = total == 0 ? 0 : (open / total * 100).round();
      return {'dept': d, 'total': total, 'resolvedPct': resolvedPct, 'inProgressPct': inProgressPct, 'openPct': openPct};
    }).toList();

    Widget buildChartRow(String title, String key, Color color) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Column(
            children: stats.map((s) {
              final pct = (s[key] as int).toDouble();
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6.0),
                child: Row(
                  children: [
                    SizedBox(width: 120, child: Text(s['dept'].toString())),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Stack(
                        children: [
                          Container(height: 18, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(6))),
                          FractionallySizedBox(widthFactor: pct / 100.0, child: Container(height: 18, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)))),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(width: 40, child: Text('${pct.toInt()}%')),
                  ],
                ),
              );
            }).toList(),
          )
        ],
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [buildChartRow('Open % by Department', 'openPct', Colors.red), const SizedBox(height: 12), buildChartRow('In-Progress % by Department', 'inProgressPct', Colors.orange), const SizedBox(height: 12), buildChartRow('Resolved % by Department', 'resolvedPct', Colors.green)]);
  }
}
