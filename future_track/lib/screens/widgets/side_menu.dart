import 'package:flutter/material.dart';
import '../dashboard_screen.dart';
import '../profile_screen.dart';

class SideMenu extends StatelessWidget {
  final String selected;
  final Function(String) onMenuSelect;

  const SideMenu({super.key, required this.selected, required this.onMenuSelect});

  @override
  Widget build(BuildContext context) {
    final items = [
      'Dashboard',
      'Profile',
      'Career Paths', // ✅ Added new section
      'Roadmap',
      'Planner',
      'Jobs',
      'Notifications',
      'Settings',
    ];

    return Container(
      width: MediaQuery.of(context).size.width < 600 ? 180 : 220, // ✅ responsive width
      color: const Color(0xFF1B2430),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Future Track',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
          Expanded(
            child: ListView(
              children: items.map((item) {
                final isActive = selected == item;
                return ListTile(
                  title: Text(
                    item,
                    style: TextStyle(
                      color: isActive ? Colors.white : Colors.white70,
                      fontSize: MediaQuery.of(context).size.width < 600 ? 14 : 16, // ✅ responsive text
                    ),
                  ),
                  selected: isActive,
                  selectedTileColor: Colors.indigo.withOpacity(0.3),
                  onTap: () => onMenuSelect(item),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
