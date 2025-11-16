import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../utils/validators.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;

  Future<void> _login() async {
    final email = _emailCtrl.text.trim().toLowerCase();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email and password required')));
      return;
    }
    if (!isValidEmail(email)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid email')));
      return;
    }
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final key = 'user_$email';
    final stored = prefs.getString(key);
    await Future.delayed(const Duration(milliseconds: 400));
    setState(() => _loading = false);
    if (stored == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No account found. Please register.')));
      return;
    }
    final data = json.decode(stored) as Map<String, dynamic>;
    if (data['password'] != pass) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Incorrect password')));
      return;
    }
    final userType = data['userType'] ?? 'Passenger';
    final department = data['department'];
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Login successful')));
    // persist current user email for simple session
    await prefs.setString('current_user', email);
    if (userType == 'Staff' && department != null) {
      Navigator.of(context).pushReplacementNamed('/staff/$department');
    } else if (userType == 'Admin') {
      Navigator.of(context).pushReplacementNamed('/admin');
    } else {
      Navigator.of(context).pushReplacementNamed('/user');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email'), enabled: !_loading),
            TextField(controller: _passCtrl, decoration: const InputDecoration(labelText: 'Password'), obscureText: true, enabled: !_loading),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _loading ? null : _login, child: _loading ? const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2)) : const Text('Login')),
            const SizedBox(height: 12),
            TextButton(onPressed: () => Navigator.of(context).pushNamed('/register'), child: const Text('Create an account')),
          ],
        ),
      ),
    );
  }
}
