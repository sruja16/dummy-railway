import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../models/complaint.dart';

class TrackComplaintScreen extends StatefulWidget {
  const TrackComplaintScreen({Key? key}) : super(key: key);

  @override
  _TrackComplaintScreenState createState() => _TrackComplaintScreenState();
}

class _TrackComplaintScreenState extends State<TrackComplaintScreen> {
  final _idCtrl = TextEditingController();
  String? _result;

  void _search() {
    final id = _idCtrl.text.trim();
    if (id.isEmpty) return;
    _findById(id);
  }

  Future<void> _findById(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('complaints') ?? <String>[];
    final parsed = list.map((e) => Complaint.fromJson(json.decode(e))).toList();
    final matches = parsed.where((c) => c.id == id).toList();
    if (matches.isEmpty) {
      setState(() => _result = 'No complaint found with id $id');
    } else {
      final found = matches.first;
      setState(() => _result = 'Complaint ${found.id}: ${found.status}\nCategory: ${found.category}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Track Complaint'), actions: [IconButton(icon: const Icon(Icons.settings), onPressed: () => Navigator.of(context).pushNamed('/settings'))]),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(controller: _idCtrl, decoration: const InputDecoration(labelText: 'Complaint ID')),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _search, child: const Text('Search')),
            const SizedBox(height: 16),
            if (_result != null) Text(_result!),
          ],
        ),
      ),
    );
  }
}
