import 'package:flutter/material.dart';

class FeedbackPage extends StatelessWidget {
  const FeedbackPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Feedback")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: List.generate(3, (index) {
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: ListTile(
              leading: const Icon(Icons.feedback, color: Colors.purple),
              title: Text("Feedback ${index + 1}"),
              subtitle: Text("This is a sample feedback message ${index + 1}."),
            ),
          );
        }),
      ),
    );
  }
}
