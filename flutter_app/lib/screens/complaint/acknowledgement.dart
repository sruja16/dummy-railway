import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ComplaintAcknowledgement extends StatefulWidget {
  final Map<String, dynamic> complaintJson;
  const ComplaintAcknowledgement({Key? key, required this.complaintJson}) : super(key: key);

  @override
  State<ComplaintAcknowledgement> createState() => _ComplaintAcknowledgementState();
}

class _ComplaintAcknowledgementState extends State<ComplaintAcknowledgement> {
  @override
  void initState() {
    super.initState();
    // Auto-copy complaint id once the page is shown
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final id = widget.complaintJson['id'] ?? '';
      if (id.toString().isNotEmpty) {
        await Clipboard.setData(ClipboardData(text: id.toString()));
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Complaint ID copied to clipboard')));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.complaintJson;
    final id = j['id'] ?? '';
    final name = j['fullName'] ?? '';
    final train = j['trainNumber'] ?? '';
    final dept = j['category'] ?? '';
    final phone = j['phone'] ?? '';
    final location = j['location'] ?? '';
    final desc = j['description'] ?? '';
    final photo = j['photoBase64'];

    return Scaffold(
      appBar: AppBar(title: const Text('Acknowledgement')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Complaint submitted successfully', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('Complaint ID: ', style: TextStyle(fontWeight: FontWeight.w600)),
                        Expanded(child: SelectableText(id, style: const TextStyle(fontSize: 14))),
                        IconButton(
                          icon: const Icon(Icons.copy),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: id.toString()));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Complaint ID copied')));
                          },
                        )
                      ],
                    ),
                    const Divider(),
                    _buildRow('Name', name),
                    _buildRow('Train', train),
                    _buildRow('Department', dept),
                    _buildRow('Phone', phone),
                    _buildRow('Location', location),
                    const SizedBox(height: 8),
                    const Text('Description', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(desc),
                    if (photo != null && (photo).toString().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text('Photo', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Center(
                        child: Image.memory(
                          base64Decode(photo.toString()),
                          height: 160,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ]
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.home),
              label: const Text('Back to Home'),
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        child: Row(
          children: [
            Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w600)),
            Expanded(child: Text(value)),
          ],
        ),
      );
}
