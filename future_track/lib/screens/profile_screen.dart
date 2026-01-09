import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_core/firebase_core.dart';
import '../firebase_config.dart';
import 'widgets/profile_form.dart';
import 'widgets/profile_view.dart';
import '../services/database_service.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onNavigateToCareerPaths;
  
  const ProfileScreen({Key? key, this.onNavigateToCareerPaths}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isEditing = false; // Default to view mode - only edit if no profile exists
  bool _isLoading = true;
  bool _hasProfile = false;
  final user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    // Move the profile check to after the widget is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkProfileExists();
    });
  }

  // Check if user has existing profile data
  Future<void> _checkProfileExists() async {
    if (user == null) {
      setState(() {
        _hasProfile = false;
        _isEditing = true;
        _isLoading = false;
      });
      return;
    }
    
    try {
      final ref = DatabaseService.instance.userProfile(user!.uid);
      
      // Add timeout to prevent infinite loading
      final snapshot = await ref.get().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Database connection timeout');
        },
      );
      
      setState(() {
        _hasProfile = snapshot.exists && snapshot.value != null;
        _isEditing = !_hasProfile; // Only start in edit mode if no profile exists
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error checking profile: $e');
      setState(() {
        _hasProfile = false;
        _isEditing = true; // Default to edit mode if error
        _isLoading = false;
      });
    }
  }

  // Called when user successfully saves the profile
  void _onProfileSaved() {
    setState(() {
      _hasProfile = true;
      _isEditing = false; // Switch to view mode after saving
    });
    _showNextActionDialog(context);
  }

  // ✅ Step 1: Dialog after saving profile
  void _showNextActionDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E2738),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Profile Saved Successfully!',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Would you like to preview your profile or get AI-based career path suggestions?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _isEditing = false); // Switch to Profile View
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _askForCareerSuggestion(context);
              });
            },
            child: const Text('Preview Profile',
                style: TextStyle(color: Colors.indigoAccent)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _navigateToCareerPaths(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Suggest Career Paths'),
          ),
        ],
      ),
    );
  }

  // ✅ Step 2: Dialog after preview (Ask if AI should suggest careers)
  void _askForCareerSuggestion(BuildContext context) {
    Future.delayed(const Duration(milliseconds: 400), () {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF1E2738),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text(
            'Next Step',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Would you like AI to analyze your profile and suggest suitable career paths?',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Not Now', style: TextStyle(color: Colors.white70)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _navigateToCareerPaths(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Yes, Suggest Careers'),
            ),
          ],
        ),
      );
    });
  }

  // ✅ Step 3: Navigate to Career Paths (Side Menu Route)
  void _navigateToCareerPaths(BuildContext context) {
    Navigator.pushNamed(context, '/careerPaths');
  }

  // ✅ Step 4: Allow switching between edit/view anytime
  void _toggleEditMode() {
    setState(() => _isEditing = !_isEditing);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFF0F1624),
        appBar: AppBar(
          backgroundColor: const Color(0xFF1B2430),
          elevation: 0,
          title: const Text(
            "Profile", 
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: Colors.deepPurpleAccent),
              const SizedBox(height: 16),
              Text(
                'Loading your profile...',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F1624),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B2430),
        elevation: 0,
        title: Text(
          _isEditing ? "Edit Profile" : "My Profile", 
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          if (_hasProfile) // Only show toggle if profile exists
            Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: _isEditing 
                    ? Colors.green.withOpacity(0.2) 
                    : Colors.deepPurpleAccent.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: Icon(
                  _isEditing ? Icons.visibility : Icons.edit,
                  color: _isEditing ? Colors.green : Colors.deepPurpleAccent,
                ),
                tooltip: _isEditing ? "View Profile" : "Edit Profile",
                onPressed: _toggleEditMode,
              ),
            ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        switchInCurve: Curves.easeInOut,
        switchOutCurve: Curves.easeInOut,
        child: _isEditing
            ? ProfileForm(
                key: const ValueKey("ProfileForm"),
                onProfileSaved: _onProfileSaved,
                onNavigateToCareerPaths: widget.onNavigateToCareerPaths,
              )
            : ProfileView(
                key: const ValueKey("ProfileView"),
                onEdit: _toggleEditMode,
                onNavigateToCareerPaths: widget.onNavigateToCareerPaths,
              ),
      ),
    );
  }
}
