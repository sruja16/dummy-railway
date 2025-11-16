import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MissingPluginException;
import '../../services/geolocation_stub.dart' if (dart.library.html) '../../services/geolocation_web.dart';
import '../../utils/validators.dart';
import '../../services/ip_geolocation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/complaint.dart';
import 'acknowledgement.dart';

class NewComplaintScreen extends StatefulWidget {
  const NewComplaintScreen({Key? key}) : super(key: key);

  @override
  _NewComplaintScreenState createState() => _NewComplaintScreenState();
}

class _NewComplaintScreenState extends State<NewComplaintScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descCtrl = TextEditingController();

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _trainCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  String _gender = 'Male';
  String _department = 'Technical';
  String? _photoBase64;
  bool _submitting = false;

  final _departments = ['Technical', 'Cleaning', 'Infrastructure', 'Safety', 'Misconduct', 'Other'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('File Complaint'), actions: [IconButton(icon: const Icon(Icons.settings), onPressed: () => Navigator.of(context).pushNamed('/settings'))]),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Full name'), validator: (v) => v == null || v.isEmpty ? 'Required' : null),
              DropdownButtonFormField<String>(value: _gender, items: const [DropdownMenuItem(value: 'Male', child: Text('Male')), DropdownMenuItem(value: 'Female', child: Text('Female')), DropdownMenuItem(value: 'Other', child: Text('Other'))], onChanged: (v) => setState(() => _gender = v ?? _gender), decoration: const InputDecoration(labelText: 'Gender')),
              TextFormField(controller: _trainCtrl, decoration: const InputDecoration(labelText: 'Train number'), validator: (v) => v == null || v.isEmpty ? 'Required' : null),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(value: _department, items: _departments.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(), onChanged: (v) => setState(() => _department = v ?? _department), decoration: const InputDecoration(labelText: 'Department')),
              const SizedBox(height: 8),
              Row(children: [
                ElevatedButton.icon(onPressed: _pickImage, icon: const Icon(Icons.camera_alt), label: const Text('Upload Image')),
                const SizedBox(width: 12),
                if (_photoBase64 != null) const Text('Image selected')
              ]),
              const SizedBox(height: 8),
              TextFormField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Phone number'), keyboardType: TextInputType.phone, validator: (v) => v == null || v.isEmpty ? 'Required' : null),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextFormField(controller: _locationCtrl, readOnly: true, decoration: const InputDecoration(labelText: 'Location (lat, lng)', hintText: 'Press Locate')),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(onPressed: _getLocation, icon: const Icon(Icons.my_location), label: const Text('Locate'))
              ]),
              const SizedBox(height: 8),
              TextFormField(controller: _descCtrl, decoration: const InputDecoration(labelText: 'Complaint description'), minLines: 3, maxLines: 6, validator: (v) => v == null || v.isEmpty ? 'Required' : null),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Submit'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final XFile? x = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1200, maxHeight: 1200);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      setState(() => _photoBase64 = base64.encode(bytes));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Image pick failed: $e')));
    }
  }

  Future<void> _getLocation() async {
    try {
      // On web, Geolocator's isLocationServiceEnabled may not be implemented.
      if (!kIsWeb) {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location services are disabled.')));
          return;
        }

        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location permission denied.')));
            return;
          }
        }
        if (permission == LocationPermission.deniedForever) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location permissions are permanently denied.')));
          return;
        }
      }

      if (kIsWeb) {
        // first try browser geolocation
        final loc = await getBrowserLocation();
        if (loc != null) {
          final lat = loc['lat']!;
          final lng = loc['lng']!;
          _locationCtrl.text = '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';
          // Debug feedback
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Location obtained (browser): ${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}')));
          print('Location obtained via browser geolocation: $lat, $lng');
          setState(() {});
        } else {
          // fallback to IP-based approximate location so user gets location automatically
          final ipLoc = await getIpLocation();
          if (ipLoc != null) {
            final lat = ipLoc['lat'] as double;
            final lng = ipLoc['lng'] as double;
            _locationCtrl.text = '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Using approximate location from IP')));
            print('IP fallback location: $lat, $lng');
            setState(() {});
          } else {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Browser geolocation unavailable or permission denied.')));
          }
        }
      } else {
        final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
        final lat = pos.latitude;
        final lng = pos.longitude;
        _locationCtrl.text = '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Location obtained (device): ${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}')));
        print('Device GPS location: $lat, $lng');
        setState(() {});
      }
    } on MissingPluginException catch (_) {
      await _showLocationFailureDialog();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not get location: $e')));
    }
  }

  Future<void> _showLocationFailureDialog() async {
    final latCtrl = TextEditingController();
    final lngCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Location unavailable'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Geolocation is unavailable or permission was denied.'),
              const SizedBox(height: 8),
              const Text('Steps to enable (browser):'),
              const Text('- Allow location permission in the browser address bar.'),
              const Text('- Ensure the app is served over HTTPS or localhost.'),
              const SizedBox(height: 12),
              const Text('Or enter location manually (lat, lng):'),
              Row(children: [Expanded(child: TextField(controller: latCtrl, decoration: const InputDecoration(hintText: 'Latitude'))), const SizedBox(width:8), Expanded(child: TextField(controller: lngCtrl, decoration: const InputDecoration(hintText: 'Longitude')))]),
              const SizedBox(height: 8),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final lat = latCtrl.text.trim();
              final lng = lngCtrl.text.trim();
              if (lat.isNotEmpty && lng.isNotEmpty) {
                _locationCtrl.text = ' $lat, $lng'.replaceFirst('\u0000', '');
                Navigator.of(ctx).pop();
                setState(() {});
                return;
              }
            },
            child: const Text('Use manual')),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final phone = _phoneCtrl.text.trim();
    if (!isValidPhone(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid phone number')));
      return;
    }

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm complaint'),
        content: Text('Submit complaint for ${_nameCtrl.text.trim()}\nTrain: ${_trainCtrl.text.trim()}\nDepartment: $_department'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Submit')),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _submitting = true);
    final prefs = await SharedPreferences.getInstance();
    final listRaw = prefs.getStringList('complaints') ?? <String>[];
    final id = await _generateComplaintId(_department);
    final complaint = Complaint(
      id: id,
      fullName: _nameCtrl.text.trim(),
      gender: _gender,
      trainNumber: _trainCtrl.text.trim(),
      category: _department,
      description: _descCtrl.text.trim(),
      phone: normalizePhone(phone),
      photoBase64: _photoBase64,
      location: _locationCtrl.text.isNotEmpty ? _locationCtrl.text : null,
      // address removed; only storing lat,lng string in `location` field
      userEmail: 'local',
    );
    listRaw.insert(0, json.encode(complaint.toJson()));
    await prefs.setStringList('complaints', listRaw);
    await Future.delayed(const Duration(milliseconds: 300));
    setState(() => _submitting = false);
    // Navigate to acknowledgement page with complaint data
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ComplaintAcknowledgement(complaintJson: complaint.toJson())));
  }

  Future<String> _generateComplaintId(String department) async {
    // Map department names to 3-letter codes
    const map = {
      'Technical': 'TEC',
      'Cleaning': 'CLN',
      'Infrastructure': 'INF',
      'Safety': 'SAF',
      'Misconduct': 'MIS',
      'Other': 'OTH',
    };
    final code = map[department] ?? 'OTH';
    final prefs = await SharedPreferences.getInstance();
    final listRaw = prefs.getStringList('complaints') ?? <String>[];
    var maxNum = 0;
    for (final e in listRaw) {
      try {
        final m = json.decode(e) as Map<String, dynamic>;
        final existingId = (m['id'] ?? '').toString();
        final prefix = 'RWC$code';
        if (existingId.startsWith(prefix)) {
          final suffix = existingId.substring(prefix.length);
          final num = int.tryParse(suffix) ?? 0;
          if (num > maxNum) maxNum = num;
        }
      } catch (_) {}
    }
    final next = maxNum + 1;
    final suffixStr = next.toString().padLeft(5, '0');
    return 'RWC${code}$suffixStr';
  }
}
