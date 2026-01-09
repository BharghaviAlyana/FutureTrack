import 'package:flutter/material.dart';

class JobsScreen extends StatelessWidget {
  const JobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(title: const Text('Jobs')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.work_outline, color: Colors.indigo, size: 80),
            SizedBox(height: 16),
            Text('Job recommendations based on your skills will appear here.',
                style: TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}
