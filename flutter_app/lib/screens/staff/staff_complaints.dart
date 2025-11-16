import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rail_aid/screens/staff/complaint_detail.dart';

/// Staff complaints list view for a specific department.
class StaffComplaints extends StatefulWidget {
  final String department;
  const StaffComplaints({Key? key, required this.department}) : super(key: key);

  @override
  _StaffComplaintsState createState() => _StaffComplaintsState();
}

class _StaffComplaintsState extends State<StaffComplaints> {
  List<Map<String, dynamic>> _complaints = [];
  bool _loading = true;
  String _staffName = 'Staff';
  String _staffEmail = '';
  String _searchQuery = '';
  String _statusFilter = 'all';
  final Set<String> _selected = <String>{};

  @override
  void initState() {
    super.initState();
    _loadComplaints();
  }


  Future<void> _loadComplaints() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();

    final current = prefs.getString('current_user');
    if (current != null) {
      final userRaw = prefs.getString('user_$current');
      if (userRaw != null) {
        try {
          final j = json.decode(userRaw) as Map<String, dynamic>;
          _staffName = j['name'] ?? current;
        } catch (_) {
          _staffName = current;
        }
      } else {
        _staffName = current;
      }
      _staffEmail = current;
    }

    final raw = prefs.getStringList('complaints') ?? <String>[];
    final list = raw.map<Map<String, dynamic>>((e) {
      try {
        return json.decode(e) as Map<String, dynamic>;
      } catch (_) {
        return <String, dynamic>{};
      }
    }).where((m) => m.isNotEmpty && (m['category'] ?? '') == widget.department).toList();

    setState(() {
      _complaints = list;
      _loading = false;
    });
  }

  Future<void> _updateComplaintStatus(String id, String newStatus) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('complaints') ?? <String>[];
    final updated = raw.map((e) {
      try {
        final m = json.decode(e) as Map<String, dynamic>;
        if ((m['id'] ?? '') == id) {
          m['status'] = newStatus;
        }
        return json.encode(m);
      } catch (_) {
        return e;
      }
    }).toList();
    await prefs.setStringList('complaints', updated);
    await _loadComplaints();
  }

  Future<void> _bulkUpdateStatus(String status) async {
    if (_selected.isEmpty) return;
    final cnt = _selected.length;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('complaints') ?? <String>[];
    final updated = raw.map((e) {
      try {
        final m = json.decode(e) as Map<String, dynamic>;
        if (_selected.contains((m['id'] ?? '').toString())) {
          m['status'] = status;
        }
        return json.encode(m);
      } catch (_) {
        return e;
      }
    }).toList();
    await prefs.setStringList('complaints', updated);
    _selected.clear();
    await _loadComplaints();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Updated $cnt complaints to $status')));
  }

  Future<void> _bulkAssign(String staffEmail) async {
    if (_selected.isEmpty) return;
    final cnt = _selected.length;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('complaints') ?? <String>[];
    final updated = raw.map((e) {
      try {
        final m = json.decode(e) as Map<String, dynamic>;
        if (_selected.contains((m['id'] ?? '').toString())) {
          m['assignedTo'] = staffEmail;
        }
        return json.encode(m);
      } catch (_) {
        return e;
      }
    }).toList();
    await prefs.setStringList('complaints', updated);
    _selected.clear();
    await _loadComplaints();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Assigned $cnt complaints')));
  }

  Future<void> _bulkAddNote(String note) async {
    final noteTrim = note.trim();
    if (_selected.isEmpty || noteTrim.isEmpty) return;
    final cnt = _selected.length;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('complaints') ?? <String>[];
    final updated = raw.map((e) {
      try {
        final m = json.decode(e) as Map<String, dynamic>;
        if (_selected.contains((m['id'] ?? '').toString())) {
          final notes = (m['staffNotes'] as List<dynamic>?)?.cast<String>() ?? <String>[];
          notes.insert(0, '${DateTime.now().toIso8601String()} - $noteTrim');
          m['staffNotes'] = notes;
        }
        return json.encode(m);
      } catch (_) {
        return e;
      }
    }).toList();
    await prefs.setStringList('complaints', updated);
    _selected.clear();
    await _loadComplaints();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Added note to $cnt complaints')));
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.department} Complaints'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadComplaints),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadComplaints,
              child: ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: (_complaints.isEmpty ? 1 : _complaints.length + 1),
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, idx) {
                  if (idx == 0) {
                    return Card(
                      color: Theme.of(context).colorScheme.surface,
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              CircleAvatar(radius: 28, child: Text(_staffName.isNotEmpty ? _staffName[0].toUpperCase() : 'S')),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Hello, $_staffName', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 4),
                                    Text(_staffEmail, style: const TextStyle(color: Colors.grey)),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text('Total', style: TextStyle(fontSize: 14, color: Colors.grey)),
                                  const SizedBox(height: 4),
                                  Text('${_complaints.length}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                ],
                              )
                            ]),
                            const SizedBox(height: 12),
                            Row(children: [
                              Expanded(
                                child: TextField(
                                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search by name, train, phone, or id'),
                                  onChanged: (v) => setState(() => _searchQuery = v.trim()),
                                ),
                              ),
                              const SizedBox(width: 8),
                              DropdownButton<String>(
                                value: _statusFilter,
                                items: const [
                                  DropdownMenuItem(value: 'all', child: Text('All')),
                                  DropdownMenuItem(value: 'open', child: Text('Open')),
                                  DropdownMenuItem(value: 'in-progress', child: Text('In-Progress')),
                                  DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
                                ],
                                onChanged: (v) => setState(() => _statusFilter = v ?? 'all'),
                              ),
                              const SizedBox(width: 8),
                            ])
                          ],
                        ),
                      ),
                    );
                  }

                  final filtered = _complaints.where((m) {
                    final status = (m['status'] ?? 'open').toString();
                    if (_statusFilter != 'all' && status != _statusFilter) return false;
                    if (_searchQuery.isEmpty) return true;
                    final q = _searchQuery.toLowerCase();
                    final name = (m['fullName'] ?? '').toString().toLowerCase();
                    final train = (m['trainNumber'] ?? '').toString().toLowerCase();
                    final phone = (m['phone'] ?? '').toString().toLowerCase();
                    final id = (m['id'] ?? '').toString().toLowerCase();
                    final desc = (m['description'] ?? '').toString().toLowerCase();
                    return name.contains(q) || train.contains(q) || phone.contains(q) || id.contains(q) || desc.contains(q);
                  }).toList();

                  if (filtered.isEmpty) {
                    return SizedBox(height: MediaQuery.of(context).size.height * 0.6, child: Center(child: Text('No complaints for ${widget.department}')));
                  }

                  final i = idx - 1;
                  if (i < 0 || i >= filtered.length) return const SizedBox.shrink();
                  final m = filtered[i];
                  final title = m['fullName'] ?? 'Unknown';
                  final desc = (m['description'] ?? '').toString();
                  final status = (m['status'] ?? 'open').toString();
                  final id = (m['id'] ?? '').toString();

                  return Card(
                    child: ListTile(
                      leading: Checkbox(value: _selected.contains(id), onChanged: (v) => setState(() => v == true ? _selected.add(id) : _selected.remove(id))),
                      title: Text('$title'),
                      subtitle: Text(desc, maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: DropdownButton<String>(
                        value: status,
                        items: <String>['open', 'in-progress', 'resolved'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                        onChanged: (val) async {
                          if (val == null) return;
                          await _updateComplaintStatus(m['id'] ?? '', val);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Status updated to $val')));
                        },
                      ),
                      onTap: () async {
                        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ComplaintDetail(complaintJson: m)));
                        await _loadComplaints();
                      },
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: _selected.isNotEmpty
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.done_all),
              label: Text('${_selected.length} selected'),
              onPressed: () async {
                final choice = await showModalBottomSheet<String>(
                  context: context,
                  builder: (ctx) => Wrap(children: [
                    ListTile(title: const Text('Change status to Open'), onTap: () => Navigator.of(ctx).pop('open')),
                    ListTile(title: const Text('Change status to In-Progress'), onTap: () => Navigator.of(ctx).pop('in-progress')),
                    ListTile(title: const Text('Change status to Resolved'), onTap: () => Navigator.of(ctx).pop('resolved')),
                    //ListTile(title: const Text('Assign to...'), onTap: () => Navigator.of(ctx).pop('assign')),
                    //ListTile(title: const Text('Add staff note'), onTap: () => Navigator.of(ctx).pop('note')),
                  ]),
                );
                if (choice == null) return;
                if (choice == 'assign') {
                  final ctrl = TextEditingController();
                  final ok = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                            title: const Text('Assign to'),
                            content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Staff email')),
                            actions: [
                              TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
                              ElevatedButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Assign')),
                            ],
                          ));
                  if (ok == true) await _bulkAssign(ctrl.text.trim());
                } else if (choice == 'note') {
                  final ctrl = TextEditingController();
                  final ok = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                            title: const Text('Add note to selected'),
                            content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Note')),
                            actions: [
                              TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
                              ElevatedButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Add')),
                            ],
                          ));
                  if (ok == true) await _bulkAddNote(ctrl.text.trim());
                } else {
                  await _bulkUpdateStatus(choice);
                }
              },
            )
          : null,
    );
  }
}
