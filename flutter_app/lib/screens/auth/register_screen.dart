import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../utils/validators.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String _userType = 'Passenger';
  String? _department;
  bool _loading = false;

  final _departments = ['Technical', 'Cleaning', 'Infrastructure', 'Safety', 'Misconduct'];

  Future<void> _register() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim().toLowerCase();
    final pass = _passCtrl.text;
    final confirm = _confirmCtrl.text;
    if (name.isEmpty || email.isEmpty || pass.isEmpty || confirm.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All fields are required')));
      return;
    }
    if (!isValidEmail(email)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid email')));
      return;
    }

    if (pass != confirm) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passwords do not match')));
      return;
    }
    if (!isValidPassword(pass)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password must be at least 6 characters')));
      return;
    }

    if (_userType == 'Staff' && (_department == null || _department!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select a department for staff')));
      return;
    }
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final key = 'user_$email';
    final exists = prefs.getString(key);
    if (exists != null) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Account already exists for this email')));
      return;
    }
    final data = {
      'name': name,
      'email': email,
      'password': pass,
      'userType': _userType,
      'department': _department,
    };
    await prefs.setString(key, json.encode(data));
    await Future.delayed(const Duration(milliseconds: 300));
    setState(() => _loading = false);
    // Show confirmation dialog before redirect
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Registered'),
        content: Text('Account created for $name ($email). Proceed to login?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Stay')),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pushReplacementNamed('/login');
            },
            child: const Text('Login'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Full name'), enabled: !_loading),
            TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email'), enabled: !_loading),
            TextField(controller: _passCtrl, decoration: const InputDecoration(labelText: 'Password'), obscureText: true, enabled: !_loading),
            TextField(controller: _confirmCtrl, decoration: const InputDecoration(labelText: 'Confirm password'), obscureText: true, enabled: !_loading),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _userType,
              items: const [
                DropdownMenuItem(value: 'Passenger', child: Text('Passenger')),
                DropdownMenuItem(value: 'Staff', child: Text('Staff')),
                DropdownMenuItem(value: 'Admin', child: Text('Admin')),
              ],
              onChanged: (v) => setState(() => _userType = v ?? _userType),
              decoration: const InputDecoration(labelText: 'User type'),
            ),
            if (_userType == 'Staff') ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _department,
                items: _departments.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: (v) => setState(() => _department = v),
                decoration: const InputDecoration(labelText: 'Select department'),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _loading ? null : _register, child: _loading ? const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2)) : const Text('Register')),
          ],
        ),
      ),
    );
  }
}
