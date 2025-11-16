import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminAnalysis extends StatefulWidget {
  const AdminAnalysis({Key? key}) : super(key: key);

  @override
  State<AdminAnalysis> createState() => _AdminAnalysisState();
}

class _AdminAnalysisState extends State<AdminAnalysis> {
  bool _loading = true;
  List<Map<String, dynamic>> _complaints = [];

  final List<String> _departments = ['Technical', 'Cleaning', 'Infrastructure', 'Safety', 'Misconduct', 'Other'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('complaints') ?? <String>[];
    final list = raw.map<Map<String, dynamic>>((e) {
      try {
        return json.decode(e) as Map<String, dynamic>;
      } catch (_) {
        return <String, dynamic>{};
      }
    }).where((m) => m.isNotEmpty).toList();
    setState(() {
      _complaints = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analysis'), actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData), IconButton(icon: const Icon(Icons.settings), onPressed: () => Navigator.of(context).pushNamed('/settings'))]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _buildKpiRow(),
                  const SizedBox(height: 16),
                  const Text('Complaints by Department', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  _buildDepartmentBars(),
                  const SizedBox(height: 16),
                  const Text('Status Breakdown', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  _buildStatusBreakdown(),
                  const SizedBox(height: 20),
                  const Text('Recent complaints', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  _buildRecentList(),
                ]),
              ),
            ),
    );
  }

  Widget _buildKpiRow() {
    final total = _complaints.length;
    final resolved = _complaints.where((m) => (m['status'] ?? '') == 'resolved').length;
    final inProgress = _complaints.where((m) => (m['status'] ?? '') == 'in-progress').length;
    final open = _complaints.where((m) => (m['status'] ?? '') == 'open').length;
    Widget card(String label, String value, {Color? color}) => Card(
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(color: Colors.grey)), const SizedBox(height: 8), Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color ?? Colors.black))]),
          ),
        );

    return Column(children: [
      Row(children: [
      Expanded(child: card('Total', '$total')),
      const SizedBox(width: 8),
      Expanded(child: card('Resolved', '$resolved', color: Colors.green)),
      const SizedBox(width: 8),
      Expanded(child: card('In-Progress', '$inProgress', color: Colors.orange)),
      const SizedBox(width: 8),
      Expanded(child: card('Open', '$open', color: Colors.red)),
    ]),
    const SizedBox(height: 12),
    // Most and least successful departments
    Builder(builder: (context) {
      final deptStats = _departments.map((d) {
        final dept = _complaints.where((m) => (m['category'] ?? '') == d).toList();
        final total = dept.length;
        final resolved = dept.where((m) => (m['status'] ?? '') == 'resolved').length;
        final inProgress = dept.where((m) => (m['status'] ?? '') == 'in-progress').length;
        final score = total == 0 ? 0.0 : (resolved + inProgress * 0.5) / total * 100.0;
        return {'dept': d, 'total': total, 'score': score, 'resolved': resolved, 'inProgress': inProgress};
      }).toList();
      if (deptStats.isEmpty) return const SizedBox.shrink();
      final nonZero = deptStats.where((s) => (s['total'] as int) > 0).toList();
      // if all depts have zero total, fall back to deptStats
      final consider = nonZero.isNotEmpty ? nonZero : deptStats;
      consider.sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));
      final best = consider.first;
      final Map<String, dynamic>? worst = consider.length > 1 ? consider.last : null;
      Widget statCard(Map<String, dynamic>? s, String title) => Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: s == null
                    ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: Colors.grey)), const SizedBox(height: 6), const Text('N/A', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), const SizedBox(height: 6), const Text('Not enough data')])
                    : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: Colors.grey)), const SizedBox(height: 6), Text('${s['dept']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), const SizedBox(height: 6), Text('Success: ${(s['score'] as double).round()}%'), Text('Total: ${s['total']}  Resolved: ${s['resolved']}  In-Progress: ${s['inProgress']}')]),
              ),
            ),
          );

      return Row(children: [statCard(best, 'Most Successful'), const SizedBox(width: 8), statCard(worst, 'Least Successful')]);
    }),
    ]);
  }

  Widget _buildDepartmentBars() {
    final maxCount = _departments.map((d) => _complaints.where((m) => (m['category'] ?? '') == d).length).fold<int>(0, (p, e) => e > p ? e : p);
    return Column(children: _departments.map((d) {
      final count = _complaints.where((m) => (m['category'] ?? '') == d).length;
      final pct = maxCount == 0 ? 0.0 : (count / maxCount);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        child: Row(children: [Expanded(flex: 2, child: Text(d)), const SizedBox(width: 8), Expanded(flex: 6, child: Stack(children: [Container(height: 20, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(6))), FractionallySizedBox(widthFactor: pct, child: Container(height: 20, decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(6)))), Positioned.fill(child: Center(child: Text('$count', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),),),])), const SizedBox(width: 8), Text('$count')]),
      );
    }).toList());
  }

  Widget _buildStatusBreakdown() {
    final total = _complaints.length.toDouble();
    final resolved = _complaints.where((m) => (m['status'] ?? '') == 'resolved').length.toDouble();
    final inProgress = _complaints.where((m) => (m['status'] ?? '') == 'in-progress').length.toDouble();
    final open = _complaints.where((m) => (m['status'] ?? '') == 'open').length.toDouble();
    if (total == 0) return const Center(child: Text('No data'));
    Widget rowItem(Color c, String label, double value) => Row(children: [Container(width: 12, height: 12, color: c), const SizedBox(width: 8), Text('$label (${((value / total) * 100).round()}%)')]);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(children: [rowItem(Colors.green, 'Resolved', resolved), const SizedBox(height: 6), rowItem(Colors.orange, 'In-Progress', inProgress), const SizedBox(height: 6), rowItem(Colors.red, 'Open', open)]),
      ),
    );
  }

  Widget _buildRecentList() {
    final recent = _complaints.take(6).toList();
    if (recent.isEmpty) return const Center(child: Text('No complaints yet'));
    return Column(children: recent.map((m) => Card(child: ListTile(title: Text('${m['id'] ?? ''}  —  ${m['category'] ?? ''}'), subtitle: Text((m['description'] ?? '')?.toString() ?? ''), trailing: Text((m['status'] ?? '').toString())))).toList());
  }
}
