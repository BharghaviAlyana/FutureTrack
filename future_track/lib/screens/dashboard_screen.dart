import 'package:flutter/material.dart';
import 'widgets/side_menu.dart';
import 'widgets/top_bar.dart';
import 'utils/app_colors.dart';
import 'profile_screen.dart';
import 'goals_screen.dart';
import 'planner_screen.dart';
import 'roadmap_screen.dart';
import 'jobs_screen.dart';
import 'notifications_screen.dart';
import 'settings_screen.dart';
import 'career_path_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String selected = 'Dashboard';
  Map<String, dynamic>? selectedCareerDetails;
  Map<String, dynamic>? userProfile;

  Future<Widget> _loadRoadmapScreen() async {
    print('🔍 Loading roadmap screen...');
    
    // If we already have career details from recent selection, use them
    if (selectedCareerDetails != null && userProfile != null) {
      print('✅ Using cached career details: ${selectedCareerDetails!["title"]}');
      return RoadmapScreen(
        selectedCareer: selectedCareerDetails!["title"],
        resumeLink: userProfile?["resumeLink"] ?? FirebaseAuth.instance.currentUser?.email ?? '',
        userProfile: userProfile,
        careerDetails: selectedCareerDetails,
      );
    }

    try {
      // Get current user
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('❌ No authenticated user found');
        return const Center(
          child: Text(
            'Please sign in to view your roadmap',
            style: TextStyle(color: Colors.white),
          ),
        );
      }

      final userId = user.uid;
      print('👤 Loading data for user: $userId');
      
      // Load user profile
      final profileRef = DatabaseService.instance.userProfile(userId);
      final profileSnapshot = await profileRef.get();
      
      Map<String, dynamic>? loadedProfile;
      if (profileSnapshot.exists && profileSnapshot.value != null) {
        final profileValue = profileSnapshot.value;
        if (profileValue is Map) {
          loadedProfile = Map<String, dynamic>.from(profileValue.cast<String, dynamic>());
          print('📋 Profile loaded: ${loadedProfile['name']}');
        }
      } else {
        print('⚠️ No profile data found');
      }

      // Load career selection
      final selectionRef = DatabaseService.instance.ref('career_selections/$userId');
      final selectionSnapshot = await selectionRef.get();
      
      print('🔍 Checking career selection at: career_selections/$userId');
      print('📊 Selection exists: ${selectionSnapshot.exists}');
      
      if (selectionSnapshot.exists && selectionSnapshot.value != null) {
        final selectionValue = selectionSnapshot.value;
        print('🗂️ Selection data type: ${selectionValue.runtimeType}');
        print('🗂️ Selection raw data: $selectionValue');
        
        if (selectionValue is Map) {
          final selectionData = Map<String, dynamic>.from(selectionValue.cast<String, dynamic>());
          print('✅ Selection data parsed successfully');
          print('🗂️ Available keys: ${selectionData.keys.toList()}');
          
          Map<String, dynamic>? careerData;
          
          // First, try to get the finalCareer (new format)
          final finalCareer = selectionData['finalCareer'];
          print('🎯 Final career data: $finalCareer');
          
          if (finalCareer != null && finalCareer is Map) {
            careerData = Map<String, dynamic>.from(finalCareer.cast<String, dynamic>());
            print('🚀 Found finalCareer data for: ${careerData["title"]}');
          } else {
            // Fallback: look for career details in suggestedCareers (old format)
            final selectedCareer = selectionData['selectedCareer'];
            final suggestedCareers = selectionData['suggestedCareers'];
            
            print('🔍 Fallback: Looking for $selectedCareer in suggested careers');
            
            if (selectedCareer != null && suggestedCareers is List) {
              for (final career in suggestedCareers) {
                if (career is Map && career['title'] == selectedCareer) {
                  careerData = Map<String, dynamic>.from(career.cast<String, dynamic>());
                  print('🚀 Found career data in suggestions for: ${careerData["title"]}');
                  break;
                }
              }
            }
          }
          
          if (careerData != null) {
            // Update state with loaded data
            setState(() {
              selectedCareerDetails = careerData;
              userProfile = loadedProfile;
            });
            
            return RoadmapScreen(
              selectedCareer: careerData["title"],
              resumeLink: loadedProfile?["resumeLink"] ?? user.email ?? '',
              userProfile: loadedProfile,
              careerDetails: careerData,
            );
          } else {
            print('❌ No career data found in finalCareer or suggested careers');
          }
        } else {
          print('❌ Selection data is not a Map: ${selectionValue.runtimeType}');
        }
      } else {
        print('❌ No career selection data found');
      }

      // No career selection found
      print('❌ No valid career selection found, showing guidance message');
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.route, size: 64, color: Colors.white60),
            SizedBox(height: 16),
            Text(
              'No career path selected yet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Please visit Career Paths to select a career and generate your roadmap',
              style: TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );

    } catch (e) {
      print('💥 Error loading roadmap data: $e');
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Error loading roadmap: $e',
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
  }

  Widget _buildContent() {
    switch (selected) {
    case 'Dashboard':
      return const Center(
        child: Text('Main Dashboard Content', style: TextStyle(color: Colors.white)),
      );
    case 'Profile':
      return ProfileScreen(
        onNavigateToCareerPaths: () {
          setState(() {
            selected = 'Career Paths';
          });
        },
      );
    case 'Goals':
      return const GoalsScreen();
    case 'Career Paths':
      final resumeLink = FirebaseAuth.instance.currentUser?.email ?? '';
      return CareerPathScreen(
        resumeLink: resumeLink,
        onCareerSelected: (careerDetails, profile) {
          setState(() {
            selectedCareerDetails = careerDetails;
            userProfile = profile;
            selected = 'Roadmap'; // Auto-switch to roadmap view
          });
        },
      );
    case 'Planner':
      return PlannerScreen();
    case 'Roadmap':
      // Check if we have career details from career selection, otherwise load from Firebase
      return FutureBuilder<Widget>(
        future: _loadRoadmapScreen(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.white),
            );
          }
          return snapshot.data ?? const Center(
            child: Text(
              'No career path data found. Please visit Career Paths first.',
              style: TextStyle(color: Colors.white),
            ),
          );
        },
      );
    case 'Jobs':
      return const JobsScreen();
    case 'Notifications':
      return const NotificationsScreen();
    case 'Settings':
      return const SettingsScreen();
    default:
      return const Center(
        child: Text('Page Not Found', style: TextStyle(color: Colors.white)),
      );
  }
}


  void _handleMenuSelect(String value) {
    setState(() => selected = value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          SideMenu(selected: selected, onMenuSelect: _handleMenuSelect),
          Expanded(
            child: Column(
              children: [
                const TopBar(),
                Expanded(child: _buildContent()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
