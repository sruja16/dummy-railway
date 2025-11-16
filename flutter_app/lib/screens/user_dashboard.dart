import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import 'chatbot_placeholder.dart';
import 'package:rail_aid/screens/user/profile_user.dart';
import '../../models/complaint.dart';

class UserDashboard extends StatefulWidget {
  const UserDashboard({Key? key}) : super(key: key);

  @override
  _UserDashboardState createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  int _currentIndex = 0;

  List<Widget> get _pages => [
        _UserHome(),
        const ProfileUser(),
        const ChatbotPlaceholder(),
      ];

  void _onTap(int idx) => setState(() => _currentIndex = idx);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTap,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble), label: 'Chatbot'),
        ],
      ),
    );
  }
}

class _UserHome extends StatefulWidget {
  @override
  State<_UserHome> createState() => _UserHomeState();
}

class _UserHomeState extends State<_UserHome> {
  String _name = 'Guest';
  List<Complaint> _complaints = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getString('current_user');
    if (current != null) {
      final userRaw = prefs.getString('user_$current');
      if (userRaw != null) {
        final j = json.decode(userRaw) as Map<String, dynamic>;
        setState(() => _name = j['name'] ?? current);
      } else {
        setState(() => _name = current);
      }
    }
    final list = prefs.getStringList('complaints') ?? <String>[];
    setState(() => _complaints = list.map((e) => Complaint.fromJson(json.decode(e))).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('User Dashboard'), actions: [IconButton(icon: const Icon(Icons.settings), onPressed: () => Navigator.of(context).pushNamed('/settings'))]),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Hello, $_name', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total complaints', style: TextStyle(fontSize: 16)),
                    Text('${_complaints.length}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              icon: const Icon(Icons.report),
              label: const Text('Register complaint'),
              onPressed: () async {
                await Navigator.of(context).pushNamed('/complaint/new');
                _loadData();
              },
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              icon: const Icon(Icons.search),
              label: const Text('Track complaint by ID'),
              onPressed: () => Navigator.of(context).pushNamed('/complaint/track'),
            ),
            const SizedBox(height: 20),
            const Text('My recent complaints', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Expanded(
              child: _complaints.isEmpty
                  ? const Center(child: Text('No complaints yet'))
                  : ListView.builder(
                      itemCount: _complaints.length.clamp(0, 5),
                        itemBuilder: (context, i) {
                          final c = _complaints[i];
                          final id = c.id;
                          final desc = c.description;
                          final category = c.category;
                          final status = c.status;
                          return ListTile(
                            leading: const Icon(Icons.report_problem),
                            title: Text('$id  —  $category'),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(desc, maxLines: 2, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Text(status, style: const TextStyle(color: Colors.grey)),
                              ],
                            ),
                            onTap: () {},
                          );
                        },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
