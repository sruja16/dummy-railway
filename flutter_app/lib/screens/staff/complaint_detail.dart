import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
// image picker and clipboard features removed during revert

class ComplaintDetail extends StatefulWidget {
  final Map<String, dynamic> complaintJson;
  const ComplaintDetail({Key? key, required this.complaintJson}) : super(key: key);

  @override
  _ComplaintDetailState createState() => _ComplaintDetailState();
}

class _ComplaintDetailState extends State<ComplaintDetail> {
  late Map<String, dynamic> c;
  String _staffName = 'Staff';
  String _staffEmail = '';

  @override
  void initState() {
    super.initState();
    c = Map<String, dynamic>.from(widget.complaintJson);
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

  Future<void> _saveChanges() async {
    // show saving UI if needed (flag removed)
    final prefs = await SharedPreferences.getInstance();
    final listRaw = prefs.getStringList('complaints') ?? <String>[];
    final idx = listRaw.indexWhere((e) {
      try {
        final m = json.decode(e) as Map<String, dynamic>;
        return m['id'] == c['id'];
      } catch (_) {
        return false;
      }
    });
    if (idx >= 0) {
      listRaw[idx] = json.encode(c);
      await prefs.setStringList('complaints', listRaw);
    }
    // saving complete
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved')));
  }


  @override
  Widget build(BuildContext context) {
    final id = c['id'] ?? '';
    final title = c['fullName'] ?? 'Complaint';
    final status = c['status'] ?? 'open';
    final phone = c['phone'] ?? '';
    final train = c['trainNumber'] ?? '';
    final desc = c['description'] ?? '';
    final loc = c['location'] ?? '';
    final notes = (c['staffNotes'] as List<dynamic>?)?.cast<String>() ?? <String>[];

    return Scaffold(
      appBar: AppBar(title: Text('Complaint $id')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(radius: 28, child: const Icon(Icons.report)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), Text('Status: ${status.toString().toUpperCase()}')])),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(_staffName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)), const SizedBox(height: 4), Text(_staffEmail, style: const TextStyle(color: Colors.grey))])
          ]),
          const SizedBox(height: 12),
          // show attached photo if present
          if ((c['photoBase64'] as String?)?.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  base64Decode((c['photoBase64'] as String)),
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text('Train: $train'),
          const SizedBox(height: 8),
          Text('Phone: $phone'),
          const SizedBox(height: 8),
          Text('Location: $loc'),
          const SizedBox(height: 12),
          Text('Description', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(desc),
          const SizedBox(height: 18),
          Row(children: [
            OutlinedButton(
                onPressed: status == 'in-progress'
                    ? null
                    : () async {
                        c['status'] = 'in-progress';
                        await _saveChanges();
                        setState(() {});
                      },
                child: const Text('Mark In-Progress')),
            const SizedBox(width: 12),
            OutlinedButton(
                onPressed: status == 'resolved'
                    ? null
                    : () async {
                        c['status'] = 'resolved';
                        await _saveChanges();
                        setState(() {});
                      },
                child: const Text('Mark Resolved')),
          ]),
          // templates removed in revert
          const SizedBox(height: 12),
          //const Text('Staff Notes', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...notes.map((n) => ListTile(title: Text(n))).toList(),
        ]),
      ),
    );
  }
}
