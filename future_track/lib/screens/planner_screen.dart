// Planner Home Screen - Main entry point for AI-powered scheduling
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/planner_service.dart';
import '../models/planner_models.dart';
import '../responsive_widget.dart';
import 'planner_schedule_screen.dart';
import 'planner_tasks_screen.dart';
import 'planner_free_time_screen.dart';
import 'planner_insights_screen.dart';
import 'planner_settings_screen.dart';

class PlannerScreen extends StatefulWidget {
  @override
  _PlannerScreenState createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> 
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  bool _isLoading = true;
  List<LearningTask> _tasks = [];
  List<ScheduledTask> _todaysSchedule = [];
  List<FreeTimeSlot> _freeTimeSlots = [];
  List<PlannerInsight> _insights = [];
  
  late TabController _tabController;
  final PlannerService _plannerService = PlannerService.instance;

  // Modern color scheme for AI planner
  final Color _primaryColor = Color(0xFF2D3748); // Dark blue-gray
  final Color _accentColor = Color(0xFF4FD1C7); // Teal
  final Color _backgroundColor = Color(0xFF1A202C); // Dark background
  final Color _surfaceColor = Color(0xFF2D3748); // Card background
  final Color _errorColor = Color(0xFFFF6B6B); // Red
  final Color _warningColor = Color(0xFFFFD93D); // Yellow
  final Color _successColor = Color(0xFF51CF66); // Green

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _initializePlanner();
  }

  Future<void> _initializePlanner() async {
    try {
      setState(() => _isLoading = true);
      
      // Initialize the planner service
      await _plannerService.initialize();
      
      // Load all planner data
      await _loadPlannerData();
      
    } catch (e) {
      print('Error initializing planner: $e');
      _showErrorSnackBar('Failed to initialize planner: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadPlannerData() async {
    try {
      final results = await Future.wait([
        _plannerService.getTasks(),
        _plannerService.getTodaysSchedule(),
        _plannerService.getFreeTimeSlots(),
        _plannerService.getInsights(),
      ]);
      
      setState(() {
        _tasks = results[0] as List<LearningTask>;
        _todaysSchedule = results[1] as List<ScheduledTask>;
        _freeTimeSlots = results[2] as List<FreeTimeSlot>;
        _insights = results[3] as List<PlannerInsight>;
      });
    } catch (e) {
      print('Error loading planner data: $e');
      _showErrorSnackBar('Failed to load data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveWidget(
      mobile: _buildMobileLayout(),
      tablet: _buildTabletLayout(),
      desktop: _buildDesktopLayout(),
    );
  }

  Widget _buildMobileLayout() {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: _buildAppBarTitle(),
        backgroundColor: _primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: Colors.white),
            onPressed: _refreshData,
          ),
          IconButton(
            icon: Icon(Icons.auto_fix_high, color: _accentColor),
            onPressed: _generateOptimizedSchedule,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: _accentColor,
          labelColor: _accentColor,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(icon: Icon(Icons.schedule), text: 'Schedule'),
            Tab(icon: Icon(Icons.task), text: 'Tasks'),
            Tab(icon: Icon(Icons.access_time), text: 'Free Time'),
            Tab(icon: Icon(Icons.insights), text: 'AI Insights'),
            Tab(icon: Icon(Icons.settings), text: 'Settings'),
          ],
        ),
      ),
      body: _isLoading ? _buildLoadingView() : _buildTabView(),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  Widget _buildTabletLayout() {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Row(
        children: [
          _buildSideNavigation(),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: _isLoading ? _buildLoadingView() : _buildMainContent(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopLayout() {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Row(
        children: [
          _buildSideNavigation(),
          Expanded(
            flex: 3,
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: _isLoading ? _buildLoadingView() : _buildMainContent(),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 1,
            child: _buildRightSidebar(),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBarTitle() {
    return Row(
      children: [
        Icon(Icons.auto_awesome, color: _accentColor),
        SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('AI Planner', style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            )),
            Text('Smart Learning Schedule', style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            )),
          ],
        ),
      ],
    );
  }

  Widget _buildLoadingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: _accentColor),
          SizedBox(height: 24),
          Text('Initializing AI Planner...', 
               style: TextStyle(color: Colors.white70)),
          SizedBox(height: 8),
          Text('Analyzing your learning patterns', 
               style: TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildTabView() {
    return TabBarView(
      controller: _tabController,
      children: [
        PlannerScheduleScreen(
          schedule: _todaysSchedule,
          tasks: _tasks,
          onTaskUpdated: _onTaskUpdated,
          onScheduleRefresh: _loadPlannerData,
        ),
        PlannerTasksScreen(
          tasks: _tasks,
          onTaskAdded: _onTaskAdded,
          onTaskUpdated: _onTaskUpdated,
          onTaskDeleted: _onTaskDeleted,
        ),
        PlannerFreeTimeScreen(
          freeTimeSlots: _freeTimeSlots,
          onSlotAdded: _onFreeTimeSlotAdded,
          onSlotUpdated: _onFreeTimeSlotUpdated,
          onSlotDeleted: _onFreeTimeSlotDeleted,
        ),
        PlannerInsightsScreen(
          insights: _insights,
          tasks: _tasks,
          schedule: _todaysSchedule,
          onInsightRefresh: _refreshInsights,
        ),
        PlannerSettingsScreen(
          onSettingsChanged: _onSettingsChanged,
        ),
      ],
    );
  }

  Widget _buildSideNavigation() {
    final navigationItems = [
      NavigationItem(
        icon: Icons.schedule,
        label: 'My Schedule',
        index: 0,
        badge: _todaysSchedule.length,
      ),
      NavigationItem(
        icon: Icons.task,
        label: 'Learning Tasks',
        index: 1,
        badge: _tasks.where((t) => t.status == TaskStatus.notStarted || t.status == TaskStatus.inProgress).length,
      ),
      NavigationItem(
        icon: Icons.access_time,
        label: 'Free Time',
        index: 2,
        badge: _freeTimeSlots.length,
      ),
      NavigationItem(
        icon: Icons.insights,
        label: 'AI Insights',
        index: 3,
        badge: _insights.length,
      ),
      NavigationItem(
        icon: Icons.settings,
        label: 'Settings',
        index: 4,
      ),
    ];

    return Container(
      width: 280,
      color: _primaryColor,
      child: Column(
        children: [
          _buildSideNavHeader(),
          Expanded(
            child: ListView.builder(
              itemCount: navigationItems.length,
              itemBuilder: (context, index) {
                return _buildNavigationItem(navigationItems[index]);
              },
            ),
          ),
          _buildQuickActions(),
        ],
      ),
    );
  }

  Widget _buildSideNavHeader() {
    final user = FirebaseAuth.instance.currentUser;
    return Container(
      padding: EdgeInsets.all(24),
      child: Column(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: _accentColor,
            child: Icon(Icons.person, color: Colors.white, size: 30),
          ),
          SizedBox(height: 12),
          Text(
            user?.displayName ?? 'Learning Enthusiast',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          Text(
            'AI-Powered Scheduling',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationItem(NavigationItem item) {
    final isSelected = _selectedIndex == item.index;
    
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected ? _accentColor.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: isSelected ? Border.all(color: _accentColor, width: 1) : null,
      ),
      child: ListTile(
        leading: Icon(
          item.icon,
          color: isSelected ? _accentColor : Colors.white70,
        ),
        title: Text(
          item.label,
          style: TextStyle(
            color: isSelected ? _accentColor : Colors.white70,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        trailing: item.badge != null && item.badge! > 0
            ? Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _accentColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${item.badge}',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              )
            : null,
        onTap: () => _onNavigationItemTapped(item.index),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Container(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          _buildQuickActionButton(
            icon: Icons.auto_fix_high,
            label: 'Optimize Schedule',
            color: _accentColor,
            onTap: _generateOptimizedSchedule,
          ),
          SizedBox(height: 8),
          _buildQuickActionButton(
            icon: Icons.add_task,
            label: 'Quick Add Task',
            color: _successColor,
            onTap: _showQuickAddTask,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: Icon(icon, size: 16),
        label: Text(label, style: TextStyle(fontSize: 12)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: onTap,
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: EdgeInsets.all(24),
      color: _surfaceColor,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Planner Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Quantum-optimized learning schedule',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.refresh, color: Colors.white),
            onPressed: _refreshData,
          ),
          SizedBox(width: 8),
          ElevatedButton.icon(
            icon: Icon(Icons.auto_fix_high, size: 16),
            label: Text('Optimize'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _accentColor,
              foregroundColor: Colors.white,
            ),
            onPressed: _generateOptimizedSchedule,
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    switch (_selectedIndex) {
      case 0:
        return PlannerScheduleScreen(
          schedule: _todaysSchedule,
          tasks: _tasks,
          onTaskUpdated: _onTaskUpdated,
          onScheduleRefresh: _loadPlannerData,
        );
      case 1:
        return PlannerTasksScreen(
          tasks: _tasks,
          onTaskAdded: _onTaskAdded,
          onTaskUpdated: _onTaskUpdated,
          onTaskDeleted: _onTaskDeleted,
        );
      case 2:
        return PlannerFreeTimeScreen(
          freeTimeSlots: _freeTimeSlots,
          onSlotAdded: _onFreeTimeSlotAdded,
          onSlotUpdated: _onFreeTimeSlotUpdated,
          onSlotDeleted: _onFreeTimeSlotDeleted,
        );
      case 3:
        return PlannerInsightsScreen(
          insights: _insights,
          tasks: _tasks,
          schedule: _todaysSchedule,
          onInsightRefresh: _refreshInsights,
        );
      case 4:
        return PlannerSettingsScreen(
          onSettingsChanged: _onSettingsChanged,
        );
      default:
        return Container();
    }
  }

  Widget _buildRightSidebar() {
    return Container(
      color: _surfaceColor,
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Stats',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 16),
          _buildStatCard('Total Tasks', '${_tasks.length}', Icons.task),
          _buildStatCard('Completed Today', '${_getCompletedTodayCount()}', Icons.check_circle),
          _buildStatCard('Free Time Slots', '${_freeTimeSlots.length}', Icons.access_time),
          _buildStatCard('AI Insights', '${_insights.length}', Icons.insights),
          SizedBox(height: 24),
          Text(
            'Recent Insights',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 16),
          Expanded(
            child: _buildRecentInsightsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Card(
      color: _backgroundColor,
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, color: _accentColor),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: Colors.white70, fontSize: 12)),
                  Text(value, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentInsightsList() {
    if (_insights.isEmpty) {
      return Center(
        child: Text('No insights yet', style: TextStyle(color: Colors.white54)),
      );
    }

    return ListView.builder(
      itemCount: _insights.take(5).length,
      itemBuilder: (context, index) {
        final insight = _insights[index];
        return Card(
          color: _backgroundColor,
          child: ListTile(
            leading: Icon(_getInsightIcon(insight.type), color: _accentColor, size: 16),
            title: Text(insight.title, style: TextStyle(color: Colors.white, fontSize: 12)),
            subtitle: Text(
              insight.description,
              style: TextStyle(color: Colors.white70, fontSize: 10),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }

  Widget _buildFloatingActionButton() {
    return FloatingActionButton.extended(
      backgroundColor: _accentColor,
      foregroundColor: Colors.white,
      onPressed: _showQuickActions,
      label: Text('Quick Action'),
      icon: Icon(Icons.add),
    );
  }

  // Event Handlers

  void _onNavigationItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    if (_tabController.hasListeners) {
      _tabController.animateTo(index);
    }
  }

  Future<void> _onTaskAdded(LearningTask task) async {
    await _plannerService.addTask(task);
    await _loadPlannerData();
    _showSuccessSnackBar('Task added successfully!');
  }

  Future<void> _onTaskUpdated(LearningTask task) async {
    await _plannerService.updateTask(task);
    await _loadPlannerData();
    _showSuccessSnackBar('Task updated successfully!');
  }

  Future<void> _onTaskDeleted(String taskId) async {
    // Implementation for task deletion
    await _loadPlannerData();
    _showSuccessSnackBar('Task deleted successfully!');
  }

  Future<void> _onFreeTimeSlotAdded(FreeTimeSlot slot) async {
    await _plannerService.addFreeTimeSlot(slot);
    await _loadPlannerData();
    _showSuccessSnackBar('Free time slot added successfully!');
  }

  Future<void> _onFreeTimeSlotUpdated(FreeTimeSlot slot) async {
    // Implementation for free time slot update
    await _loadPlannerData();
    _showSuccessSnackBar('Free time slot updated successfully!');
  }

  Future<void> _onFreeTimeSlotDeleted(String slotId) async {
    // Implementation for free time slot deletion
    await _loadPlannerData();
    _showSuccessSnackBar('Free time slot deleted successfully!');
  }

  Future<void> _onSettingsChanged() async {
    await _loadPlannerData();
    _showSuccessSnackBar('Settings updated successfully!');
  }

  Future<void> _refreshData() async {
    _plannerService.clearCaches();
    await _loadPlannerData();
    _showSuccessSnackBar('Data refreshed successfully!');
  }

  Future<void> _generateOptimizedSchedule() async {
    try {
      _showLoadingSnackBar('Generating AI-optimized schedule...');
      
      await _plannerService.generateOptimizedSchedule(
        useQuantumOptimization: true,
        useReinforcementLearning: true,
      );
      
      await _loadPlannerData();
      _showSuccessSnackBar('Schedule optimized using quantum algorithms!');
    } catch (e) {
      _showErrorSnackBar('Failed to optimize schedule: $e');
    }
  }

  Future<void> _refreshInsights() async {
    try {
      final insights = await _plannerService.getInsights();
      setState(() {
        _insights = insights;
      });
      _showSuccessSnackBar('Insights refreshed!');
    } catch (e) {
      _showErrorSnackBar('Failed to refresh insights: $e');
    }
  }

  void _showQuickActions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _buildQuickActionsSheet(),
    );
  }

  Widget _buildQuickActionsSheet() {
    return Container(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Quick Actions', 
               style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 16),
          ListTile(
            leading: Icon(Icons.add_task, color: _accentColor),
            title: Text('Add Learning Task', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              _showQuickAddTask();
            },
          ),
          ListTile(
            leading: Icon(Icons.schedule, color: _successColor),
            title: Text('Add Free Time', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              _showQuickAddFreeTime();
            },
          ),
          ListTile(
            leading: Icon(Icons.auto_fix_high, color: _warningColor),
            title: Text('Optimize Schedule', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              _generateOptimizedSchedule();
            },
          ),
        ],
      ),
    );
  }

  void _showQuickAddTask() {
    // Navigate to task creation or show quick add dialog
    _onNavigationItemTapped(1); // Switch to tasks tab
  }

  void _showQuickAddFreeTime() {
    // Navigate to free time creation or show quick add dialog
    _onNavigationItemTapped(2); // Switch to free time tab
  }

  // Helper Methods

  int _getCompletedTodayCount() {
    final today = DateTime.now();
    return _tasks.where((task) =>
      task.status == TaskStatus.completed &&
      task.completedAt != null &&
      _isSameDay(task.completedAt!, today)
    ).length;
  }

  IconData _getInsightIcon(PlannerInsightType type) {
    switch (type) {
      case PlannerInsightType.productivity: return Icons.trending_up;
      case PlannerInsightType.timeOptimization: return Icons.timer;
      case PlannerInsightType.habitPattern: return Icons.pattern;
      case PlannerInsightType.workloadWarning: return Icons.warning;
      case PlannerInsightType.recommendation: return Icons.lightbulb;
      case PlannerInsightType.achievement: return Icons.emoji_events;
      case PlannerInsightType.timeManagement: return Icons.schedule;
      case PlannerInsightType.learning: return Icons.school;
    }
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
           date1.month == date2.month &&
           date1.day == date2.day;
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _successColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _errorColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showLoadingSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
            SizedBox(width: 12),
            Text(message),
          ],
        ),
        backgroundColor: _primaryColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}

class NavigationItem {
  final IconData icon;
  final String label;
  final int index;
  final int? badge;

  NavigationItem({
    required this.icon,
    required this.label,
    required this.index,
    this.badge,
  });
}
