import 'package:flutter/material.dart';

class ChatbotPlaceholder extends StatelessWidget {
  const ChatbotPlaceholder({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chatbot'), actions: [IconButton(icon: const Icon(Icons.settings), onPressed: () => Navigator.of(context).pushNamed('/settings'))]),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('Chatbot placeholder — integrate your bot here.'),
        ),
      ),
    );
  }
}
