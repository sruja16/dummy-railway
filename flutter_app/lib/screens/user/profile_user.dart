import 'package:flutter/material.dart';

class ProfileUser extends StatelessWidget {
  const ProfileUser({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), actions: [IconButton(icon: const Icon(Icons.settings), onPressed: () => Navigator.of(context).pushNamed('/settings'))]),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(radius: 36, child: Icon(Icons.person, size: 36)),
            const SizedBox(height: 12),
            const Text('Name: Demo User'),
            const SizedBox(height: 8),
            const Text('Email: demo@example.com'),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: () => Navigator.of(context).pushReplacementNamed('/login'), child: const Text('Logout')),
          ],
        ),
      ),
    );
  }
}
