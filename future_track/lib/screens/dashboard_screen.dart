import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
// Import your existing widgets and screens
import 'widgets/side_menu.dart'; // Your existing side menu
import 'widgets/top_bar.dart'; // Your existing top bar
import 'utils/app_colors.dart'; // Your existing colors
import 'profile_screen.dart';
import 'smart_planner_screen.dart';
import 'roadmap_screen.dart' as roadmap;
import 'jobs_screen.dart';
import 'notifications_screen.dart';
import 'settings_screen.dart';
import 'career_path_screen.dart';
import '../services/database_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _MainDashboardScreenState();
}

class _MainDashboardScreenState extends State<DashboardScreen> {
  String selected = 'Dashboard';

  Widget _buildContent() {
    switch (selected) {
      case 'Dashboard':
        return _DashboardScreen(
          onNavigateToCareerPath: () => setState(() => selected = 'Career Paths'),
          onNavigateToRoadmap: () => setState(() => selected = 'Roadmap'),
          onNavigateToPlanner: () => setState(() => selected = 'Planner'),
        );
      case 'Profile':
        return const ProfileScreen();
      case 'Career Paths':
        return const CareerPathScreen(resumeLink: 'https://example.com/resume.pdf');
      case 'Planner':
        return const SmartPlannerScreen();
      case 'Roadmap':
        return const _SelectedCareerRoadmapLoader();
      case 'Jobs':
        return const JobScreen();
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

// This is just the Dashboard Overview widget
// You'll integrate it into your existing DashboardScreen

class _DashboardScreen extends StatefulWidget {
  final VoidCallback onNavigateToCareerPath;
  final VoidCallback onNavigateToRoadmap;
  final VoidCallback onNavigateToPlanner;

  const _DashboardScreen({
    required this.onNavigateToCareerPath,
    required this.onNavigateToRoadmap,
    required this.onNavigateToPlanner,
  });

  @override
  State<_DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<_DashboardScreen> {
  bool isLoading = true;
  Map<String, dynamic>? userProfile;
  Map<String, dynamic>? careerSelection;
  List<Map<String, dynamic>> todayTasks = [];
  List<Map<String, dynamic>> upcomingReminders = [];
  int totalModules = 0;
  int completedModules = 0;
  int learningStreak = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() => isLoading = false);
        return;
      }

      // Load user profile
      final profileDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (profileDoc.exists) {
        userProfile = profileDoc.data();
      }

      // Load career selection
      final careerDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('roadmaps')
          .limit(1)
          .get();

      if (careerDoc.docs.isNotEmpty) {
        careerSelection = careerDoc.docs.first.data();
        careerSelection!['id'] = careerDoc.docs.first.id;
      }

      // Load today's tasks
      final today = DateTime.now();
      final tasksSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('scheduled_tasks')
          .where('scheduledDate', isGreaterThanOrEqualTo: Timestamp.fromDate(
            DateTime(today.year, today.month, today.day)
          ))
          .where('scheduledDate', isLessThan: Timestamp.fromDate(
            DateTime(today.year, today.month, today.day + 1)
          ))
          .limit(5)
          .get();

      todayTasks = tasksSnapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();

      // Calculate progress from all roadmaps
      final roadmapsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('roadmaps')
          .get();

      int total = 0;
      int completed = 0;

      for (var roadmapDoc in roadmapsSnapshot.docs) {
        final roadmap = roadmapDoc.data();
        final phases = roadmap['phases'] as List?;

        if (phases != null) {
          for (var phase in phases) {
            final topics = phase['topics'] as List?;
            if (topics != null) {
              total += topics.length;

              // Check progress for each topic
              final progressDoc = await FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .collection('roadmap_progress')
                  .doc(roadmap['careerPath'].replaceAll(' ', '_').toLowerCase())
                  .get();

              if (progressDoc.exists) {
                final progressData = progressDoc.data();
                for (var topic in topics) {
                  final topicId = topic['id'];
                  if (progressData?['topics']?[topicId]?['completed'] == true) {
                    completed++;
                  }
                }
              }
            }
          }
        }
      }

      totalModules = total;
      completedModules = completed;

      // Calculate learning streak
      learningStreak = await _calculateLearningStreak(user.uid);

      // Load upcoming reminders
      final remindersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('scheduled_tasks')
          .where('scheduledDate', isGreaterThan: Timestamp.fromDate(today))
          .orderBy('scheduledDate')
          .limit(3)
          .get();

      upcomingReminders = remindersSnapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();

      setState(() => isLoading = false);
    } catch (e) {
      debugPrint('Error loading dashboard data: $e');
      setState(() => isLoading = false);
    }
  }

  Future<int> _calculateLearningStreak(String userId) async {
    try {
      final now = DateTime.now();
      int streak = 0;
      DateTime checkDate = DateTime(now.year, now.month, now.day);

      // Check backwards from today
      for (int i = 0; i < 30; i++) {
        final dayStart = Timestamp.fromDate(checkDate);
        final dayEnd = Timestamp.fromDate(checkDate.add(const Duration(days: 1)));

        final learningSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('daily_learning')
            .where('date', isGreaterThanOrEqualTo: dayStart)
            .where('date', isLessThan: dayEnd)
            .limit(1)
            .get();

        if (learningSnapshot.docs.isEmpty) {
          break;
        }

        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      }

      return streak;
    } catch (e) {
      debugPrint('Error calculating streak: $e');
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.blue),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Header
          _buildWelcomeHeader(),
          const SizedBox(height: 24),

          // Quick Stats Row
          _buildQuickStats(),
          const SizedBox(height: 24),

          // Main Content Grid
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    _buildProgressCard(),
                    const SizedBox(height: 16),
                    _buildTodaysTasks(),
                    const SizedBox(height: 16),
                    _buildRoadmapModules(),
                  ],
                ),
              ),
              const SizedBox(width: 16),

              // Right Column
              Expanded(
                flex: 1,
                child: Column(
                  children: [
                    _buildJobSuggestions(),
                    const SizedBox(height: 16),
                    _buildUpcomingReminders(),
                    const SizedBox(height: 16),
                    _buildOverallProgress(),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeHeader() {
    final firstName = userProfile?['firstName'] ?? 'User';
    final now = DateTime.now();
    final hour = now.hour;
    String greeting = 'Good Morning';
    if (hour >= 12 && hour < 17) {
      greeting = 'Good Afternoon';
    } else if (hour >= 17) {
      greeting = 'Good Evening';
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$greeting, $firstName! 👋',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  careerSelection != null
                      ? 'Keep up the great work on your ${careerSelection!['careerPath']} journey!'
                      : 'Ready to start your learning journey?',
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          if (careerSelection == null)
            ElevatedButton.icon(
              onPressed: widget.onNavigateToCareerPath,
              icon: const Icon(Icons.explore),
              label: const Text('Choose Career Path'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF1E3A8A),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            icon: Icons.emoji_events,
            iconColor: Colors.amber,
            title: 'Learning Streak',
            value: '$learningStreak Days',
            subtitle: 'Keep it up!',
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            icon: Icons.check_circle,
            iconColor: Colors.green,
            title: 'Completed',
            value: '$completedModules',
            subtitle: 'Modules done',
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            icon: Icons.pending_actions,
            iconColor: Colors.orange,
            title: 'In Progress',
            value: '${totalModules - completedModules}',
            subtitle: 'Modules remaining',
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            icon: Icons.calendar_today,
            iconColor: Colors.blue,
            title: 'Today',
            value: '${todayTasks.length}',
            subtitle: 'Tasks scheduled',
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withOpacity(0.4),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressCard() {
    final progress = totalModules > 0 ? (completedModules / totalModules * 100).round() : 0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.trending_up, color: Colors.blue, size: 24),
              SizedBox(width: 12),
              Text(
                'Progress',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Modules Completed: $completedModules/$totalModules',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              Text(
                '$progress% COMPLETED',
                style: const TextStyle(
                  color: Colors.amber,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress / 100,
              backgroundColor: Colors.white.withOpacity(0.1),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
              minHeight: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodaysTasks() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.today, color: Colors.green, size: 24),
                  SizedBox(width: 12),
                  Text(
                    "Today's Tasks",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: widget.onNavigateToPlanner,
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (todayTasks.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.check_circle_outline, 
                      color: Colors.white.withOpacity(0.3), 
                      size: 48
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No tasks scheduled for today',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...todayTasks.take(3).map((task) => _buildTaskItem(task)).toList(),
        ],
      ),
    );
  }

  Widget _buildTaskItem(Map<String, dynamic> task) {
    final status = task['status'] ?? 'scheduled';
    Color statusColor = Colors.orange;
    IconData statusIcon = Icons.schedule;

    if (status == 'completed') {
      statusColor = Colors.green;
      statusIcon = Icons.check_circle;
    } else if (status == 'in_progress') {
      statusColor = Colors.blue;
      statusIcon = Icons.play_circle;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(statusIcon, color: statusColor, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task['title'] ?? 'Untitled Task',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (task['timeSlot'] != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${task['timeSlot']['startTime']} - ${task['timeSlot']['endTime']}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status.toUpperCase(),
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoadmapModules() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.school, color: Colors.purple, size: 24),
                  SizedBox(width: 12),
                  Text(
                    'Roadmap Modules',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              if (careerSelection != null)
                TextButton(
                  onPressed: widget.onNavigateToRoadmap,
                  child: const Text('View Roadmap'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (careerSelection == null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.map_outlined, 
                      color: Colors.white.withOpacity(0.3), 
                      size: 48
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Choose a career path to see your roadmap',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: widget.onNavigateToCareerPath,
                      child: const Text('Get Started'),
                    ),
                  ],
                ),
              ),
            )
          else
            _buildModulePreview(),
        ],
      ),
    );
  }

  Widget _buildModulePreview() {
    if (careerSelection == null) return const SizedBox.shrink();

    final phases = careerSelection!['phases'] as List?;
    if (phases == null || phases.isEmpty) return const SizedBox.shrink();

    final currentPhase = phases.first;
    final topics = currentPhase['topics'] as List?;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '1',
                  style: TextStyle(
                    color: Colors.blue,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentPhase['title'] ?? 'Phase 1',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      currentPhase['description'] ?? '',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (topics != null && topics.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Next Topic: ${topics.first['title']}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildJobSuggestions() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.work, color: Colors.teal, size: 24),
              SizedBox(width: 12),
              Text(
                'Job Suggestions',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildJobCard(
            title: 'Frontend Intern - Acme Corp',
            skills: 'React, JS, CSS',
          ),
        ],
      ),
    );
  }

  Widget _buildJobCard({required String title, required String skills}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Skills: $skills',
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingReminders() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.notifications_active, color: Colors.orange, size: 24),
              SizedBox(width: 12),
              Text(
                'Upcoming Reminders',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (upcomingReminders.isEmpty)
            Text(
              'No upcoming reminders',
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 14,
              ),
            )
          else
            ...upcomingReminders.map((reminder) => _buildReminderItem(reminder)).toList(),
        ],
      ),
    );
  }

  Widget _buildReminderItem(Map<String, dynamic> reminder) {
    final date = (reminder['scheduledDate'] as Timestamp).toDate();
    final dayName = DateFormat('EEEE').format(date);
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.orange,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dayName,
                  style: const TextStyle(
                    color: Colors.orange,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  reminder['title'] ?? 'Task',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverallProgress() {
    final progress = totalModules > 0 ? (completedModules / totalModules * 100).round() : 0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          const Text(
            'Overall Progress',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 150,
            height: 150,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress / 100,
                  strokeWidth: 12,
                  backgroundColor: Colors.white.withOpacity(0.1),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                ),
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$progress%',
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Text(
                        'Complete',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRoadmapState extends StatelessWidget {
  final VoidCallback onSelectCareer;

  const _EmptyRoadmapState({required this.onSelectCareer});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.map_outlined,
            size: 80,
            color: Colors.white.withOpacity(0.3),
          ),
          const SizedBox(height: 24),
          const Text(
            'No Career Path Selected',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Choose a career path to see your personalized roadmap',
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onSelectCareer,
            icon: const Icon(Icons.explore),
            label: const Text('Choose Career Path'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              textStyle: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedCareerRoadmapLoader extends StatefulWidget {
  const _SelectedCareerRoadmapLoader();

  @override
  State<_SelectedCareerRoadmapLoader> createState() => _SelectedCareerRoadmapLoaderState();
}

class _SelectedCareerRoadmapLoaderState extends State<_SelectedCareerRoadmapLoader> {
  late final Future<_RoadmapLaunchData?> _roadmapDataFuture;

  @override
  void initState() {
    super.initState();
    _roadmapDataFuture = _loadRoadmapData();
  }

  Future<_RoadmapLaunchData?> _loadRoadmapData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    String? careerPath;
    Map<String, dynamic> userProfile = {};
    Map<String, dynamic> careerDetails = {};

    final selectionSnapshot =
        await DatabaseService.instance.ref('career_selections/${user.uid}').get();
    if (selectionSnapshot.exists && selectionSnapshot.value is Map) {
      final selectionData = Map<String, dynamic>.from(selectionSnapshot.value as Map);
      final selectedCareer = selectionData['selectedCareer']?.toString().trim();
      if (selectedCareer != null && selectedCareer.isNotEmpty) {
        careerPath = selectedCareer;
      }

      if (selectionData['userProfile'] is Map) {
        userProfile = Map<String, dynamic>.from(selectionData['userProfile'] as Map);
      }
      if (selectionData['finalCareer'] is Map) {
        careerDetails = Map<String, dynamic>.from(selectionData['finalCareer'] as Map);
      }
    }

    if (careerPath == null || careerPath.isEmpty) {
      final roadmapsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('roadmaps')
          .limit(1)
          .get();
      if (roadmapsSnapshot.docs.isNotEmpty) {
        final roadmapDoc = roadmapsSnapshot.docs.first;
        final roadmapData = roadmapDoc.data();
        careerPath = (roadmapData['careerPath']?.toString().trim().isNotEmpty ?? false)
            ? roadmapData['careerPath'].toString().trim()
            : roadmapDoc.id.replaceAll('_', ' ');
        careerDetails = {...roadmapData, ...careerDetails};
      }
    }

    if (careerPath == null || careerPath.isEmpty) return null;
    if (careerDetails['careerPath'] == null) {
      careerDetails['careerPath'] = careerPath;
    }

    final resumeLink = userProfile['resumeLink']?.toString() ?? '';
    return _RoadmapLaunchData(
      careerPath: careerPath,
      resumeLink: resumeLink,
      userProfile: userProfile,
      careerDetails: careerDetails,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_RoadmapLaunchData?>(
      future: _roadmapDataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'Unable to load roadmap details',
              style: TextStyle(color: Colors.white70),
            ),
          );
        }

        final data = snapshot.data;
        if (data == null) {
          return const Center(
            child: Text(
              'No career path selected. Choose one in Career Paths.',
              style: TextStyle(color: Colors.white70),
            ),
          );
        }

        return roadmap.RoadmapScreen(
          careerPath: data.careerPath,
          resumeLink: data.resumeLink,
          userProfile: data.userProfile,
          careerDetails: data.careerDetails,
        );
      },
    );
  }
}

class _RoadmapLaunchData {
  final String careerPath;
  final String resumeLink;
  final Map<String, dynamic> userProfile;
  final Map<String, dynamic> careerDetails;

  const _RoadmapLaunchData({
    required this.careerPath,
    required this.resumeLink,
    required this.userProfile,
    required this.careerDetails,
  });
}
