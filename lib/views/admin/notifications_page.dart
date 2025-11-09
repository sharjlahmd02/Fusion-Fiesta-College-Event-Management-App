import 'package:flutter/material.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final List<Map<String, dynamic>> notifications = [
    {"id": 1, "text": "3 events pending approval", "time": "1h ago", "read": false},
    {"id": 2, "text": "New organizer signed up", "time": "5h ago", "read": true},
    {"id": 3, "text": "Gallery image flagged", "time": "1 day ago", "read": false},
  ];

  void _toggleRead(int id) {
    setState(() {
      final idx = notifications.indexWhere((n) => n['id'] == id);
      if (idx != -1) notifications[idx]['read'] = !(notifications[idx]['read'] as bool);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: notifications.length,
      itemBuilder: (context, i) {
        final n = notifications[i];
        return Card(
          color: n['read'] ? Colors.white : Colors.grey[100],
          child: ListTile(
            leading: Icon(n['read'] ? Icons.mark_email_read : Icons.mark_email_unread, color: const Color(0xFF6A1B9A)),
            title: Text(n['text']),
            subtitle: Text(n['time']),
            trailing: IconButton(
              icon: Icon(n['read'] ? Icons.circle_outlined : Icons.circle, color: n['read'] ? Colors.grey : Colors.green),
              onPressed: () => _toggleRead(n['id']),
            ),
          ),
        );
      },
    );
  }
}
