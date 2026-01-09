import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../responsive_widget.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Future Track Dashboard'),
        actions: [
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pushReplacementNamed(context, '/login');
            },
            icon: const Icon(Icons.logout),
          )
        ],
      ),
      body: ResponsiveWidget(
        mobile: _buildDashboardLayout(context, user, 16),
        tablet: _buildDashboardLayout(context, user, 32),
        desktop: _buildDashboardLayout(context, user, 80),
      ),
    );
  }

  Widget _buildDashboardLayout(
      BuildContext context, User? user, double padding) {
    return Padding(
      padding: EdgeInsets.all(padding),
      child: Center(
        child: Text(
          'Welcome, ${user?.email ?? "User"}!',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
