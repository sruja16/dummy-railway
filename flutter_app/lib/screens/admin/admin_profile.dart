import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';




class AdminProfile extends StatefulWidget {
  const AdminProfile({Key? key}) : super(key: key);

  @override
  State<AdminProfile> createState() => _AdminProfileState();
}

class DepartmentDonut extends StatelessWidget {
  final Map<String, int> counts;
  final List<Color> colors;
  final double size;
  const DepartmentDonut({Key? key, required this.counts, required this.colors, this.size = 160}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    final entries = counts.entries.toList();
    return Stack(alignment: Alignment.center, children: [
      SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _DepartmentDonutPainter(entries: entries, colors: colors)),
      ),
      Positioned.fill(
        child: Center(
          child: Text(total == 0 ? '0' : '${((entries.reduce((a, b) => a.value >= b.value ? a : b).value / total) * 100).round()}%', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
        ),
      )
    ]);
  }
}

class _DepartmentDonutPainter extends CustomPainter {
  final List<MapEntry<String, int>> entries;
  final List<Color> colors;
  _DepartmentDonutPainter({required this.entries, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final total = entries.fold<int>(0, (a, b) => a + b.value);
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = math.min(size.width, size.height) / 2;
    final stroke = radius * 0.5;
    final paintBg = Paint()..color = Colors.grey.shade100..style = PaintingStyle.stroke..strokeWidth = stroke;
    canvas.drawCircle(center, radius - stroke / 2, paintBg);

    if (total <= 0) return;

    double start = -math.pi / 2;
    for (var i = 0; i < entries.length; i++) {
      final value = entries[i].value.toDouble();
      if (value <= 0) continue;
      final sweep = (value / total) * 2 * math.pi;
      final paint = Paint()..color = colors[i % colors.length]..style = PaintingStyle.stroke..strokeWidth = stroke..strokeCap = StrokeCap.butt;
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius - stroke / 2), start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _AdminProfileState extends State<AdminProfile> {
  String _name = 'Admin User';
  String _email = 'admin@example.com';
  bool _editing = false;
  bool _loading = true;
  int _total = 0;
  int _open = 0;
  int _inProgress = 0;
  int _resolved = 0;

  final _nameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadKpis();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getString('current_user');
    if (current != null) {
      final userRaw = prefs.getString('user_$current');
      if (userRaw != null) {
        try {
          final j = json.decode(userRaw) as Map<String, dynamic>;
          setState(() {
            _name = j['name'] ?? current;
            _email = current;
            _nameCtrl.text = _name;
          });
        } catch (_) {}
      } else {
        setState(() {
          _name = current;
          _email = current;
          _nameCtrl.text = _name;
        });
      }
    }
  }

  Future<void> _loadKpis() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('complaints') ?? <String>[];
    final list = raw.map((e) {
      try {
        return json.decode(e) as Map<String, dynamic>;
      } catch (_) {
        return <String, dynamic>{};
      }
    }).where((m) => m.isNotEmpty).toList();
    setState(() {
      _total = list.length;
      _resolved = list.where((m) => (m['status'] ?? '') == 'resolved').length;
      _inProgress = list.where((m) => (m['status'] ?? '') == 'in-progress').length;
      _open = list.where((m) => (m['status'] ?? '') == 'open').length;
      _loading = false;
    });
  }

  Future<void> _saveName() async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getString('current_user');
    if (current != null) {
      final key = 'user_$current';
      final userRaw = prefs.getString(key);
      Map<String, dynamic> j = {};
      if (userRaw != null) {
        try {
          j = json.decode(userRaw) as Map<String, dynamic>;
        } catch (_) {}
      }
      j['name'] = _nameCtrl.text.trim();
      await prefs.setString(key, json.encode(j));
      setState(() {
        _name = _nameCtrl.text.trim();
        _editing = false;
      });
    }
  }

  Future<void> _exportCsv() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('complaints') ?? <String>[];
    final list = raw.map((e) {
      try {
        return json.decode(e) as Map<String, dynamic>;
      } catch (_) {
        return <String, dynamic>{};
      }
    }).where((m) => m.isNotEmpty).toList();
    final csvRows = <List<String>>[];
    csvRows.add(['id', 'fullName', 'trainNumber', 'category', 'status', 'phone', 'createdAt']);
    for (final m in list) {
      csvRows.add([m['id'] ?? '', m['fullName'] ?? '', m['trainNumber'] ?? '', m['category'] ?? '', m['status'] ?? '', m['phone'] ?? '', m['createdAt'] ?? '']);
    }
    final csv = csvRows.map((r) => r.map((c) => '"${c.toString().replaceAll('"', '""')}"').join(',')).join('\n');
    // For now just copy CSV to clipboard as a simple export (works cross-platform).
    // In a full app we'd save to file or trigger download on web.
    await Clipboard.setData(ClipboardData(text: csv));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('CSV copied to clipboard')));
  }

  @override
  Widget build(BuildContext context) {
    final double pOpen = _total > 0 ? _open / _total : 0.0;
    final double pInProgress = _total > 0 ? _inProgress / _total : 0.0;
    final double pResolved = _total > 0 ? _resolved / _total : 0.0;
    final departments = ['Technical', 'Cleanliness', 'Infrastructure', 'Safety', 'Staff Behavior'];
    // colors chosen to match reference image
    final deptColors = [Color(0xFF2FA6FF), Color(0xFF7F3BCB), Color(0xFFF4A300), Color(0xFF0EA58A), Color(0xFFE91E63)];
    // compute per-department counts for open and in-progress
    final prefsFuture = SharedPreferences.getInstance();
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Profile'), actions: [IconButton(icon: const Icon(Icons.settings), onPressed: () => Navigator.of(context).pushNamed('/settings'))]),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [const CircleAvatar(radius: 36, child: Icon(Icons.admin_panel_settings, size: 36)), const SizedBox(width: 12), Expanded(child: _editing ? TextField(controller: _nameCtrl) : Text(_name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))), IconButton(icon: Icon(_editing ? Icons.check : Icons.edit), onPressed: () async { if (_editing) await _saveName(); else setState(() => _editing = true); })]),
                  const SizedBox(height: 8),
                  Text('Email: $_email'),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(12.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Total', style: TextStyle(color: Colors.grey)), const SizedBox(height: 8), Text('$_total', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))])))),
                    const SizedBox(width: 8),
                    Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(12.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Open', style: TextStyle(color: Colors.grey)), const SizedBox(height: 8), Text('$_open', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red))])))),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(12.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('In-Progress', style: TextStyle(color: Colors.grey)), const SizedBox(height: 8), Text('$_inProgress', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange))])))), const SizedBox(width: 8), Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(12.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Resolved', style: TextStyle(color: Colors.grey)), const SizedBox(height: 8), Text('$_resolved', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green))]))))]),
                  const SizedBox(height: 16),
                  const Text('Status Breakdown', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [const Icon(Icons.hourglass_top, color: Colors.red), const SizedBox(width: 8), const Text('Pending', style: TextStyle(fontWeight: FontWeight.w600))]),
                                const SizedBox(height: 8),
                                Text('$_open', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
                                const SizedBox(height: 8),
                                LinearProgressIndicator(value: pOpen, color: Colors.red, backgroundColor: Colors.red.shade100),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [const Icon(Icons.autorenew, color: Colors.orange), const SizedBox(width: 8), const Text('In-Progress', style: TextStyle(fontWeight: FontWeight.w600))]),
                                const SizedBox(height: 8),
                                Text('$_inProgress', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange)),
                                const SizedBox(height: 8),
                                LinearProgressIndicator(value: pInProgress, color: Colors.orange, backgroundColor: Colors.orange.shade100),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [const Icon(Icons.check_circle, color: Colors.green), const SizedBox(width: 8), const Text('Resolved', style: TextStyle(fontWeight: FontWeight.w600))]),
                                const SizedBox(height: 8),
                                Text('$_resolved', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                                const SizedBox(height: 8),
                                LinearProgressIndicator(value: pResolved, color: Colors.green, backgroundColor: Colors.green.shade100),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Department breakdown cards (Pending / In-Progress) using donut + legend
                  FutureBuilder<SharedPreferences>(
                    future: prefsFuture,
                    builder: (context, spSnap) {
                      if (!spSnap.hasData) return const SizedBox.shrink();
                      final prefs = spSnap.data!;
                      final raw = prefs.getStringList('complaints') ?? <String>[];
                      final list = raw.map((e) {
                        try {
                          return json.decode(e) as Map<String, dynamic>;
                        } catch (_) {
                          return <String, dynamic>{};
                        }
                      }).where((m) => m.isNotEmpty).toList();

                      Map<String, int> countsFor(String statusKey) {
                        final Map<String, int> m = {for (var d in departments) d: 0};
                        for (final c in list) {
                          if ((c['status'] ?? '') == statusKey) {
                            final dept = (c['category'] ?? c['department'] ?? 'Other').toString();
                            if (m.containsKey(dept)) m[dept] = m[dept]! + 1;
                          }
                        }
                        return m;
                      }

                      final openCounts = countsFor('open');
                      final inProgressCounts = countsFor('in-progress');

                      Widget buildCard(String title, Map<String, int> counts) {
                        return LayoutBuilder(builder: (context, constraints) {
                          final isNarrow = constraints.maxWidth < 520;
                          final donutSize = isNarrow ? (constraints.maxWidth * 0.55).clamp(80.0, 220.0) : 160.0;

                          final legendColumn = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 12),
                              ...List.generate(departments.length, (i) {
                                final d = departments[i];
                                final value = counts[d] ?? 0;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                                  child: Row(
                                    children: [
                                      Container(width: 14, height: 14, decoration: BoxDecoration(color: deptColors[i], borderRadius: BorderRadius.circular(4))),
                                      const SizedBox(width: 12),
                                      Expanded(child: Text(d)),
                                      Text(value.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                );
                              })
                            ],
                          );

                          if (isNarrow) {
                            return Card(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  children: [
                                    Center(child: SizedBox(width: donutSize, height: donutSize, child: DepartmentDonut(counts: counts, colors: deptColors, size: donutSize))),
                                    const SizedBox(height: 12),
                                    legendColumn,
                                  ],
                                ),
                              ),
                            );
                          }

                          return Card(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                children: [
                                  SizedBox(width: donutSize, height: donutSize, child: DepartmentDonut(counts: counts, colors: deptColors, size: donutSize)),
                                  const SizedBox(width: 16),
                                  Expanded(child: legendColumn),
                                ],
                              ),
                            ),
                          );
                        });
                      }

                      return Column(
                        children: [
                          buildCard('Pending Complaints by Department', openCounts),
                          const SizedBox(height: 12),
                          buildCard('In Progress Complaints by Department', inProgressCounts),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Wrap(spacing: 8, children: [ElevatedButton.icon(icon: const Icon(Icons.file_download), label: const Text('Export CSV'), onPressed: _exportCsv), ElevatedButton.icon(icon: const Icon(Icons.logout), label: const Text('Logout'), onPressed: () => Navigator.of(context).pushReplacementNamed('/login'))]),
                ],
              ),
            ),
      ),
    );
  }
}
