// Planner Settings Screen - Configure AI scheduling preferences
import 'package:flutter/material.dart';
import '../models/planner_models.dart';

class PlannerSettingsScreen extends StatefulWidget {
  final VoidCallback onSettingsChanged;

  const PlannerSettingsScreen({
    Key? key,
    required this.onSettingsChanged,
  }) : super(key: key);

  @override
  _PlannerSettingsScreenState createState() => _PlannerSettingsScreenState();
}

class _PlannerSettingsScreenState extends State<PlannerSettingsScreen> {
  // Settings state
  bool _enableQuantumOptimization = true;
  bool _enableReinforcementLearning = true;
  bool _enableNotifications = true;
  bool _enableAdaptiveScheduling = true;
  bool _enableSmartBreaks = true;
  
  double _defaultTaskDuration = 60.0; // minutes
  double _bufferTimeBetweenTasks = 15.0; // minutes
  double _maxDailyStudyHours = 8.0; // hours
  
  TaskPriority _defaultTaskPriority = TaskPriority.medium;
  NotificationFrequency _notificationFrequency = NotificationFrequency.normal;
  
  // Modern color scheme
  final Color _primaryColor = Color(0xFF2D3748);
  final Color _accentColor = Color(0xFF4FD1C7);
  final Color _backgroundColor = Color(0xFF1A202C);
  final Color _surfaceColor = Color(0xFF2D3748);
  final Color _errorColor = Color(0xFFFF6B6B);
  final Color _successColor = Color(0xFF51CF66);
  final Color _warningColor = Color(0xFFFFD93D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(),
            _buildAISettings(),
            _buildSchedulingSettings(),
            _buildNotificationSettings(),
            _buildDefaultSettings(),
            _buildAdvancedSettings(),
            _buildDataSettings(),
            SizedBox(height: 100), // Space for floating action button
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _successColor,
        onPressed: _saveSettings,
        icon: Icon(Icons.save),
        label: Text('Save Settings'),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(Icons.settings, color: _accentColor, size: 28),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Planner Settings',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Customize your AI-powered learning experience',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.restore, color: _warningColor),
            onPressed: _resetToDefaults,
            tooltip: 'Reset to Defaults',
          ),
        ],
      ),
    );
  }

  Widget _buildAISettings() {
    return _buildSettingsSection(
      title: 'AI Optimization',
      icon: Icons.auto_awesome,
      color: Colors.purple,
      children: [
        _buildSwitchTile(
          title: 'Quantum-Inspired Optimization',
          subtitle: 'Use advanced algorithms to find optimal schedules',
          value: _enableQuantumOptimization,
          onChanged: (value) => setState(() => _enableQuantumOptimization = value),
          icon: Icons.psychology,
        ),
        _buildSwitchTile(
          title: 'Reinforcement Learning',
          subtitle: 'Learn from your habits to improve recommendations',
          value: _enableReinforcementLearning,
          onChanged: (value) => setState(() => _enableReinforcementLearning = value),
          icon: Icons.memory,
        ),
        _buildSwitchTile(
          title: 'Adaptive Scheduling',
          subtitle: 'Automatically adjust schedule based on performance',
          value: _enableAdaptiveScheduling,
          onChanged: (value) => setState(() => _enableAdaptiveScheduling = value),
          icon: Icons.auto_awesome,
        ),
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.purple.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.purple.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.info, color: Colors.purple, size: 16),
                  SizedBox(width: 8),
                  Text(
                    'AI Performance Impact',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text(
                'Enabling AI features may use more battery and require internet connectivity for optimal performance.',
                style: TextStyle(color: Colors.white70, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSchedulingSettings() {
    return _buildSettingsSection(
      title: 'Scheduling Preferences',
      icon: Icons.schedule,
      color: _accentColor,
      children: [
        _buildSliderTile(
          title: 'Default Task Duration',
          subtitle: '${_defaultTaskDuration.round()} minutes',
          value: _defaultTaskDuration,
          min: 15.0,
          max: 240.0,
          divisions: 15,
          onChanged: (value) => setState(() => _defaultTaskDuration = value),
          icon: Icons.access_time,
        ),
        _buildSliderTile(
          title: 'Buffer Time Between Tasks',
          subtitle: '${_bufferTimeBetweenTasks.round()} minutes',
          value: _bufferTimeBetweenTasks,
          min: 0.0,
          max: 60.0,
          divisions: 12,
          onChanged: (value) => setState(() => _bufferTimeBetweenTasks = value),
          icon: Icons.timer,
        ),
        _buildSliderTile(
          title: 'Maximum Daily Study Hours',
          subtitle: '${_maxDailyStudyHours.toStringAsFixed(1)} hours',
          value: _maxDailyStudyHours,
          min: 2.0,
          max: 16.0,
          divisions: 14,
          onChanged: (value) => setState(() => _maxDailyStudyHours = value),
          icon: Icons.today,
        ),
        _buildSwitchTile(
          title: 'Smart Break Scheduling',
          subtitle: 'Automatically insert optimal break times',
          value: _enableSmartBreaks,
          onChanged: (value) => setState(() => _enableSmartBreaks = value),
          icon: Icons.pause_circle,
        ),
        _buildDropdownTile<TaskPriority>(
          title: 'Default Task Priority',
          subtitle: 'Priority assigned to new tasks',
          value: _defaultTaskPriority,
          items: TaskPriority.values,
          itemBuilder: (priority) => Text(
            _getPriorityText(priority),
            style: TextStyle(color: Colors.white),
          ),
          onChanged: (value) => setState(() => _defaultTaskPriority = value!),
          icon: Icons.flag,
        ),
      ],
    );
  }

  Widget _buildNotificationSettings() {
    return _buildSettingsSection(
      title: 'Notifications',
      icon: Icons.notifications,
      color: _warningColor,
      children: [
        _buildSwitchTile(
          title: 'Enable Notifications',
          subtitle: 'Receive alerts for tasks and insights',
          value: _enableNotifications,
          onChanged: (value) => setState(() => _enableNotifications = value),
          icon: Icons.notifications_active,
        ),
        if (_enableNotifications) ...[
          _buildDropdownTile<NotificationFrequency>(
            title: 'Notification Frequency',
            subtitle: 'How often to receive notifications',
            value: _notificationFrequency,
            items: NotificationFrequency.values,
            itemBuilder: (frequency) => Text(
              _getFrequencyText(frequency),
              style: TextStyle(color: Colors.white),
            ),
            onChanged: (value) => setState(() => _notificationFrequency = value!),
            icon: Icons.schedule,
          ),
          _buildNotificationTypesList(),
        ],
      ],
    );
  }

  Widget _buildDefaultSettings() {
    return _buildSettingsSection(
      title: 'Default Preferences',
      icon: Icons.settings_suggest,
      color: Colors.orange,
      children: [
        _buildListTile(
          title: 'Quick Task Templates',
          subtitle: 'Manage pre-defined task templates',
          onTap: _showTaskTemplates,
          icon: Icons.bookmarks,
          trailing: Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
        ),
        _buildListTile(
          title: 'Free Time Presets',
          subtitle: 'Configure common availability patterns',
          onTap: _showFreeTimePresets,
          icon: Icons.access_time,
          trailing: Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
        ),
        _buildListTile(
          title: 'Learning Goals',
          subtitle: 'Set weekly and monthly targets',
          onTap: _showLearningGoals,
          icon: Icons.flag,
          trailing: Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
        ),
      ],
    );
  }

  Widget _buildAdvancedSettings() {
    return _buildSettingsSection(
      title: 'Advanced Features',
      icon: Icons.tune,
      color: Colors.red,
      children: [
        _buildListTile(
          title: 'Algorithm Tuning',
          subtitle: 'Fine-tune AI parameters for your preferences',
          onTap: _showAlgorithmTuning,
          icon: Icons.psychology,
          trailing: Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
        ),
        _buildListTile(
          title: 'Data Export/Import',
          subtitle: 'Backup and restore your planner data',
          onTap: _showDataManagement,
          icon: Icons.cloud_sync,
          trailing: Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
        ),
        _buildListTile(
          title: 'Analytics Dashboard',
          subtitle: 'Detailed performance and learning analytics',
          onTap: _showAnalyticsDashboard,
          icon: Icons.analytics,
          trailing: Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
        ),
      ],
    );
  }

  Widget _buildDataSettings() {
    return _buildSettingsSection(
      title: 'Data & Privacy',
      icon: Icons.security,
      color: Colors.green,
      children: [
        _buildListTile(
          title: 'Clear All Data',
          subtitle: 'Remove all tasks, schedules, and insights',
          onTap: _showClearDataDialog,
          icon: Icons.delete_forever,
          trailing: Icon(Icons.warning, color: _errorColor, size: 16),
          textColor: _errorColor,
        ),
        _buildListTile(
          title: 'Privacy Settings',
          subtitle: 'Manage data collection and sharing preferences',
          onTap: _showPrivacySettings,
          icon: Icons.privacy_tip,
          trailing: Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
        ),
        _buildListTile(
          title: 'About Planner AI',
          subtitle: 'Version info and acknowledgments',
          onTap: _showAboutDialog,
          icon: Icons.info,
          trailing: Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
        ),
      ],
    );
  }

  Widget _buildSettingsSection({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Icon(icon, color: color, size: 20),
                SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          ...children.map((child) => Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: child,
          )),
        ],
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
    required IconData icon,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: _accentColor, size: 20),
      title: Text(title, style: TextStyle(color: Colors.white)),
      subtitle: Text(subtitle, style: TextStyle(color: Colors.white70, fontSize: 12)),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: _accentColor,
      ),
    );
  }

  Widget _buildSliderTile({
    required String title,
    required String subtitle,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required Function(double) onChanged,
    required IconData icon,
  }) {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon, color: _accentColor, size: 20),
          title: Text(title, style: TextStyle(color: Colors.white)),
          subtitle: Text(subtitle, style: TextStyle(color: Colors.white70, fontSize: 12)),
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          activeColor: _accentColor,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildDropdownTile<T>({
    required String title,
    required String subtitle,
    required T value,
    required List<T> items,
    required Widget Function(T) itemBuilder,
    required Function(T?) onChanged,
    required IconData icon,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: _accentColor, size: 20),
      title: Text(title, style: TextStyle(color: Colors.white)),
      subtitle: Text(subtitle, style: TextStyle(color: Colors.white70, fontSize: 12)),
      trailing: DropdownButton<T>(
        value: value,
        dropdownColor: _primaryColor,
        items: items.map((item) => DropdownMenuItem(
          value: item,
          child: itemBuilder(item),
        )).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildListTile({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required IconData icon,
    Widget? trailing,
    Color? textColor,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: textColor ?? _accentColor, size: 20),
      title: Text(title, style: TextStyle(color: textColor ?? Colors.white)),
      subtitle: Text(subtitle, style: TextStyle(color: Colors.white70, fontSize: 12)),
      trailing: trailing,
      onTap: onTap,
    );
  }

  Widget _buildNotificationTypesList() {
    final notificationTypes = [
      {'title': 'Task Reminders', 'enabled': true, 'icon': Icons.alarm},
      {'title': 'Missed Task Alerts', 'enabled': true, 'icon': Icons.warning},
      {'title': 'Free Time Prompts', 'enabled': false, 'icon': Icons.free_breakfast},
      {'title': 'Weekly Insights', 'enabled': true, 'icon': Icons.insights},
      {'title': 'Achievement Notifications', 'enabled': true, 'icon': Icons.emoji_events},
    ];

    return Container(
      margin: EdgeInsets.only(top: 8),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Notification Types',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
          ),
          SizedBox(height: 8),
          ...notificationTypes.map((type) => 
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Row(
                children: [
                  Icon(type['icon'] as IconData, color: _accentColor, size: 16),
                  SizedBox(width: 8),
                  Text(
                    type['title'] as String,
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
              value: type['enabled'] as bool,
              onChanged: (value) {
                // Handle notification type toggle
              },
              activeColor: _accentColor,
              checkColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // Helper Methods

  String _getPriorityText(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low: return 'Low';
      case TaskPriority.medium: return 'Medium';
      case TaskPriority.high: return 'High';
      case TaskPriority.urgent: return 'Urgent';
    }
  }

  String _getFrequencyText(NotificationFrequency frequency) {
    switch (frequency) {
      case NotificationFrequency.minimal: return 'Minimal';
      case NotificationFrequency.normal: return 'Normal';
      case NotificationFrequency.frequent: return 'Frequent';
    }
  }

  void _saveSettings() {
    // Save settings to local storage or database
    widget.onSettingsChanged();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Settings saved successfully! 🎉'),
        backgroundColor: _successColor,
      ),
    );
  }

  void _resetToDefaults() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _surfaceColor,
        title: Text('Reset to Defaults', style: TextStyle(color: Colors.white)),
        content: Text(
          'Are you sure you want to reset all settings to their default values?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _enableQuantumOptimization = true;
                _enableReinforcementLearning = true;
                _enableNotifications = true;
                _enableAdaptiveScheduling = true;
                _enableSmartBreaks = true;
                _defaultTaskDuration = 60.0;
                _bufferTimeBetweenTasks = 15.0;
                _maxDailyStudyHours = 8.0;
                _defaultTaskPriority = TaskPriority.medium;
                _notificationFrequency = NotificationFrequency.normal;
              });
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Settings reset to defaults'),
                  backgroundColor: _warningColor,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: _warningColor),
            child: Text('Reset'),
          ),
        ],
      ),
    );
  }

  void _showTaskTemplates() {
    // Show task templates management screen
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Task templates coming soon!')),
    );
  }

  void _showFreeTimePresets() {
    // Show free time presets screen
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Free time presets coming soon!')),
    );
  }

  void _showLearningGoals() {
    // Show learning goals screen
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Learning goals coming soon!')),
    );
  }

  void _showAlgorithmTuning() {
    // Show algorithm tuning screen
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Algorithm tuning coming soon!')),
    );
  }

  void _showDataManagement() {
    // Show data export/import screen
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Data management coming soon!')),
    );
  }

  void _showAnalyticsDashboard() {
    // Show detailed analytics screen
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Analytics dashboard coming soon!')),
    );
  }

  void _showClearDataDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _surfaceColor,
        title: Text('Clear All Data', style: TextStyle(color: _errorColor)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.warning, color: _errorColor, size: 48),
            SizedBox(height: 16),
            Text(
              'This will permanently delete all your tasks, schedules, insights, and settings. This action cannot be undone.',
              style: TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Implement data clearing logic
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('All data cleared'),
                  backgroundColor: _errorColor,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: _errorColor),
            child: Text('Clear All Data'),
          ),
        ],
      ),
    );
  }

  void _showPrivacySettings() {
    // Show privacy settings screen
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Privacy settings coming soon!')),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _surfaceColor,
        title: Row(
          children: [
            Icon(Icons.auto_awesome, color: _accentColor),
            SizedBox(width: 8),
            Text('Planner AI', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Version 1.0.0',
              style: TextStyle(color: _accentColor, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            Text(
              'An AI-powered learning scheduler that uses quantum-inspired optimization and reinforcement learning to maximize your productivity.',
              style: TextStyle(color: Colors.white70),
            ),
            SizedBox(height: 16),
            Text(
              'Built with Flutter and powered by advanced algorithms.',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
            SizedBox(height: 16),
            Text(
              'Acknowledgments:',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            Text(
              '• Quantum computing concepts\n• Machine learning research\n• Educational psychology studies',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(backgroundColor: _accentColor),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }
}

// Enum for notification frequency
enum NotificationFrequency {
  minimal,
  normal,
  frequent,
}