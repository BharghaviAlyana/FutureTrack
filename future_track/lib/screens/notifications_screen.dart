import 'package:flutter/material.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(title: const Text('Notifications')),
      body: const Center(
        child: Text('No notifications yet.', style: TextStyle(color: Colors.white70)),
      ),
    );
  }
}
