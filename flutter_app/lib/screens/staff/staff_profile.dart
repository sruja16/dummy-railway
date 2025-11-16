import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StaffProfile extends StatefulWidget {
  final String department;
  const StaffProfile({Key? key, required this.department}) : super(key: key);

  @override
  _StaffProfileState createState() => _StaffProfileState();
}

class _StaffProfileState extends State<StaffProfile> {
  String _staffName = 'Staff';
  String _staffEmail = '';

  @override
  void initState() {
    super.initState();
    _loadStaffInfo();
  }

  Future<void> _loadStaffInfo() async {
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
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), actions: [IconButton(icon: const Icon(Icons.settings), onPressed: () => Navigator.of(context).pushNamed('/settings'))]),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _loadDeptComplaints(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          final total = list.length;
          final open = list.where((m) => (m['status'] ?? 'open') == 'open').length;
          final inprogress = list.where((m) => (m['status'] ?? '') == 'in-progress').length;
          final resolved = list.where((m) => (m['status'] ?? '') == 'resolved').length;
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CircleAvatar(radius: 36, child: Icon(Icons.person, size: 36)),
              const SizedBox(height: 12),
              Text('Department: ${widget.department}'),
              const SizedBox(height: 8),
              Text('Name: $_staffName'),
              if (_staffEmail.isNotEmpty) ...[const SizedBox(height: 4), Text('Email: $_staffEmail', style: const TextStyle(color: Colors.grey))],
              const SizedBox(height: 20),
              Card(child: Padding(padding: const EdgeInsets.all(12), child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [Column(children: [Text('Total', style: const TextStyle(fontWeight: FontWeight.bold)), Text('$total')]), Column(children: [Text('Open', style: const TextStyle(fontWeight: FontWeight.bold)), Text('$open')]), Column(children: [Text('In Progress', style: const TextStyle(fontWeight: FontWeight.bold)), Text('$inprogress')]), Column(children: [Text('Resolved', style: const TextStyle(fontWeight: FontWeight.bold)), Text('$resolved')])]))),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: () => Navigator.of(context).pushReplacementNamed('/login'), child: const Text('Logout')),
            ]),
          );
        },
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _loadDeptComplaints() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('complaints') ?? <String>[];
    final list = raw.map<Map<String, dynamic>>((e) {
      try {
        return json.decode(e) as Map<String, dynamic>;
      } catch (_) {
        return <String, dynamic>{};
      }
    }).where((m) => m.isNotEmpty && (m['category'] ?? '') == widget.department).toList();
    return list;
  }
}
