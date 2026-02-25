import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/database_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool remindersEnabled = true;
  bool jobAlertsEnabled = true;
  bool plannerSyncEnabled = true;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => isLoading = false);
      return;
    }

    try {
      final snap = await DatabaseService.instance
          .ref('settings/${user.uid}')
          .get();
      if (snap.exists && snap.value is Map) {
        final map = Map<String, dynamic>.from(snap.value as Map);
        remindersEnabled = map['remindersEnabled'] ?? true;
        jobAlertsEnabled = map['jobAlertsEnabled'] ?? true;
        plannerSyncEnabled = map['plannerSyncEnabled'] ?? true;
      }
    } catch (_) {
      // Use defaults if settings missing.
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _savePreference(String key, bool value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await DatabaseService.instance
        .ref('settings/${user.uid}')
        .update({key: value});
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text('Logout'),
              content: const Text('Are you sure you want to logout?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Logout'),
                ),
              ],
            );
          },
        ) ??
        false;

    if (!shouldLogout) return;
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Signed in as'),
            subtitle: Text(user?.email ?? 'Unknown user'),
            leading: const Icon(Icons.person),
          ),
          const Divider(),
          SwitchListTile(
            value: remindersEnabled,
            onChanged: (value) async {
              setState(() => remindersEnabled = value);
              await _savePreference('remindersEnabled', value);
            },
            secondary: const Icon(Icons.notifications_active),
            title: const Text('Task Reminders'),
            subtitle: const Text('Notify when planner session time starts'),
          ),
          SwitchListTile(
            value: jobAlertsEnabled,
            onChanged: (value) async {
              setState(() => jobAlertsEnabled = value);
              await _savePreference('jobAlertsEnabled', value);
            },
            secondary: const Icon(Icons.work_outline),
            title: const Text('Job Alerts'),
            subtitle: const Text('Show new job-related notifications'),
          ),
          SwitchListTile(
            value: plannerSyncEnabled,
            onChanged: (value) async {
              setState(() => plannerSyncEnabled = value);
              await _savePreference('plannerSyncEnabled', value);
            },
            secondary: const Icon(Icons.sync),
            title: const Text('Planner Notification Sync'),
            subtitle: const Text('Create reminders from planner time slots'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Go to Profile'),
            onTap: () => Navigator.of(context).pushNamed('/profile'),
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text('Logout', style: TextStyle(color: Colors.redAccent)),
            onTap: _confirmLogout,
          ),
        ],
      ),
    );
  }
}
