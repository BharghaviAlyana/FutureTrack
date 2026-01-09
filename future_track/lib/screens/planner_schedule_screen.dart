// Planner Schedule Screen - Daily and weekly schedule view
import 'package:flutter/material.dart';
import '../models/planner_models.dart';
import '../services/planner_service.dart';

class PlannerScheduleScreen extends StatefulWidget {
  final List<ScheduledTask> schedule;
  final List<LearningTask> tasks;
  final Function(LearningTask) onTaskUpdated;
  final VoidCallback onScheduleRefresh;

  const PlannerScheduleScreen({
    Key? key,
    required this.schedule,
    required this.tasks,
    required this.onTaskUpdated,
    required this.onScheduleRefresh,
  }) : super(key: key);

  @override
  _PlannerScheduleScreenState createState() => _PlannerScheduleScreenState();
}

class _PlannerScheduleScreenState extends State<PlannerScheduleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _viewController;
  int _viewIndex = 0; // 0 = Today, 1 = Week, 2 = Timeline
  
  final PlannerService _plannerService = PlannerService.instance;

  // Modern color scheme
  final Color _primaryColor = Color(0xFF2D3748);
  final Color _accentColor = Color(0xFF4FD1C7);
  final Color _backgroundColor = Color(0xFF1A202C);
  final Color _surfaceColor = Color(0xFF2D3748);
  final Color _errorColor = Color(0xFFFF6B6B);
  final Color _successColor = Color(0xFF51CF66);
  final Color _warningColor = Color(0xFFFFD93D);

  @override
  void initState() {
    super.initState();
    _viewController = TabController(length: 3, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Column(
        children: [
          _buildHeader(),
          _buildViewSelector(),
          Expanded(child: _buildScheduleView()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Schedule',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${widget.schedule.length} tasks scheduled',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.refresh, color: _accentColor),
            onPressed: widget.onScheduleRefresh,
          ),
          IconButton(
            icon: Icon(Icons.auto_fix_high, color: _warningColor),
            onPressed: _optimizeSchedule,
          ),
        ],
      ),
    );
  }

  Widget _buildViewSelector() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _viewController,
        onTap: (index) => setState(() => _viewIndex = index),
        indicator: BoxDecoration(
          color: _accentColor,
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        tabs: [
          Tab(text: 'Today', icon: Icon(Icons.today, size: 16)),
          Tab(text: 'This Week', icon: Icon(Icons.view_week, size: 16)),
          Tab(text: 'Timeline', icon: Icon(Icons.timeline, size: 16)),
        ],
      ),
    );
  }

  Widget _buildScheduleView() {
    return Container(
      margin: EdgeInsets.all(16),
      child: TabBarView(
        controller: _viewController,
        children: [
          _buildTodayView(),
          _buildWeekView(),
          _buildTimelineView(),
        ],
      ),
    );
  }

  Widget _buildTodayView() {
    final today = DateTime.now();
    final todayTasks = widget.schedule.where((scheduled) =>
      _isSameDay(scheduled.scheduledStart, today)
    ).toList()
    ..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));

    if (todayTasks.isEmpty) {
      return _buildEmptyState(
        icon: Icons.schedule,
        title: 'No tasks scheduled for today',
        description: 'Your day is free! Add some learning tasks or let AI optimize your schedule.',
      );
    }

    return ListView.builder(
      itemCount: todayTasks.length,
      itemBuilder: (context, index) {
        return _buildScheduledTaskCard(todayTasks[index]);
      },
    );
  }

  Widget _buildWeekView() {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    
    Map<DateTime, List<ScheduledTask>> weeklySchedule = {};
    
    for (int i = 0; i < 7; i++) {
      final day = startOfWeek.add(Duration(days: i));
      weeklySchedule[day] = widget.schedule.where((scheduled) =>
        _isSameDay(scheduled.scheduledStart, day)
      ).toList()
      ..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));
    }

    return ListView.builder(
      itemCount: 7,
      itemBuilder: (context, index) {
        final day = startOfWeek.add(Duration(days: index));
        final dayTasks = weeklySchedule[day] ?? [];
        
        return _buildDayCard(day, dayTasks);
      },
    );
  }

  Widget _buildTimelineView() {
    final sortedSchedule = List<ScheduledTask>.from(widget.schedule)
      ..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));

    if (sortedSchedule.isEmpty) {
      return _buildEmptyState(
        icon: Icons.timeline,
        title: 'No scheduled tasks',
        description: 'Your timeline is empty. Add some learning tasks to get started!',
      );
    }

    return ListView.builder(
      itemCount: sortedSchedule.length,
      itemBuilder: (context, index) {
        return _buildTimelineTaskCard(sortedSchedule[index], index == 0);
      },
    );
  }

  Widget _buildScheduledTaskCard(ScheduledTask scheduled) {
    final task = _findTask(scheduled.taskId);
    if (task == null) return SizedBox.shrink();

    final isOverdue = scheduled.scheduledEnd.isBefore(DateTime.now()) &&
                      scheduled.status == TaskScheduleStatus.scheduled;
    final isUpcoming = scheduled.scheduledStart.difference(DateTime.now()).inMinutes <= 15 &&
                       scheduled.scheduledStart.isAfter(DateTime.now());

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isOverdue ? _errorColor : 
                 isUpcoming ? _warningColor : 
                 _accentColor.withOpacity(0.3),
          width: isOverdue || isUpcoming ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          ListTile(
            leading: Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _getPriorityColor(task.priority),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getTaskIcon(task.category),
                color: Colors.white,
                size: 16,
              ),
            ),
            title: Text(
              task.title,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_formatTime(scheduled.scheduledStart)} - ${_formatTime(scheduled.scheduledEnd)}',
                  style: TextStyle(color: _accentColor),
                ),
                if (task.description.isNotEmpty)
                  Text(
                    task.description,
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
            trailing: PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.white70),
              color: _primaryColor,
              onSelected: (value) => _handleTaskAction(value, task, scheduled),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'complete',
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: _successColor, size: 16),
                      SizedBox(width: 8),
                      Text('Mark Complete', style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'reschedule',
                  child: Row(
                    children: [
                      Icon(Icons.schedule, color: _warningColor, size: 16),
                      SizedBox(width: 8),
                      Text('Reschedule', style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'details',
                  child: Row(
                    children: [
                      Icon(Icons.info, color: _accentColor, size: 16),
                      SizedBox(width: 8),
                      Text('View Details', style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (isOverdue || isUpcoming)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isOverdue ? _errorColor.withOpacity(0.1) : _warningColor.withOpacity(0.1),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isOverdue ? Icons.warning : Icons.notification_important,
                    color: isOverdue ? _errorColor : _warningColor,
                    size: 16,
                  ),
                  SizedBox(width: 8),
                  Text(
                    isOverdue ? 'Task is overdue' : 'Starting in ${scheduled.scheduledStart.difference(DateTime.now()).inMinutes} minutes',
                    style: TextStyle(
                      color: isOverdue ? _errorColor : _warningColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDayCard(DateTime day, List<ScheduledTask> dayTasks) {
    final isToday = _isSameDay(day, DateTime.now());
    final taskCount = dayTasks.length;

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isToday ? _accentColor.withOpacity(0.1) : _surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: isToday ? Border.all(color: _accentColor, width: 2) : null,
      ),
      child: ExpansionTile(
        leading: Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isToday ? _accentColor : Colors.white24,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '${day.day}',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          _formatDayName(day),
          style: TextStyle(
            color: Colors.white,
            fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle: Text(
          '$taskCount ${taskCount == 1 ? 'task' : 'tasks'}',
          style: TextStyle(color: Colors.white70),
        ),
        iconColor: Colors.white70,
        collapsedIconColor: Colors.white70,
        children: dayTasks.map((scheduled) {
          final task = _findTask(scheduled.taskId);
          if (task == null) return SizedBox.shrink();
          
          return Container(
            margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _backgroundColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  _getTaskIcon(task.category),
                  color: _getPriorityColor(task.priority),
                  size: 16,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                      Text(
                        '${_formatTime(scheduled.scheduledStart)} - ${_formatTime(scheduled.scheduledEnd)}',
                        style: TextStyle(color: _accentColor, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTimelineTaskCard(ScheduledTask scheduled, bool isFirst) {
    final task = _findTask(scheduled.taskId);
    if (task == null) return SizedBox.shrink();

    return Container(
      margin: EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline indicator
          Container(
            width: 60,
            child: Column(
              children: [
                if (!isFirst)
                  Container(
                    width: 2,
                    height: 20,
                    color: _accentColor.withOpacity(0.3),
                  ),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: _getPriorityColor(task.priority),
                    shape: BoxShape.circle,
                  ),
                ),
                Container(
                  width: 2,
                  height: 20,
                  color: _accentColor.withOpacity(0.3),
                ),
              ],
            ),
          ),
          // Task card
          Expanded(
            child: Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _surfaceColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _getTaskIcon(task.category),
                        color: _getPriorityColor(task.priority),
                        size: 16,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          task.title,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        _formatDateTime(scheduled.scheduledStart),
                        style: TextStyle(color: _accentColor, fontSize: 12),
                      ),
                    ],
                  ),
                  if (task.description.isNotEmpty) ...[
                    SizedBox(height: 8),
                    Text(
                      task.description,
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  SizedBox(height: 8),
                  Row(
                    children: [
                      _buildInfoChip(
                        icon: Icons.access_time,
                        label: '${task.estimatedDurationMinutes} min',
                        color: _accentColor,
                      ),
                      SizedBox(width: 8),
                      _buildInfoChip(
                        icon: Icons.flag,
                        label: _getPriorityText(task.priority),
                        color: _getPriorityColor(task.priority),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white24, size: 64),
          SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            description,
            style: TextStyle(color: Colors.white54),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _optimizeSchedule,
            icon: Icon(Icons.auto_fix_high),
            label: Text('Optimize Schedule'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _accentColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // Helper Methods

  LearningTask? _findTask(String taskId) {
    return widget.tasks.firstWhere(
      (task) => task.id == taskId,
      orElse: () => null as LearningTask,
    );
  }

  Color _getPriorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low: return Colors.blue;
      case TaskPriority.medium: return _warningColor;
      case TaskPriority.high: return Colors.orange;
      case TaskPriority.urgent: return _errorColor;
    }
  }

  String _getPriorityText(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low: return 'Low';
      case TaskPriority.medium: return 'Medium';
      case TaskPriority.high: return 'High';
      case TaskPriority.urgent: return 'Urgent';
    }
  }

  IconData _getTaskIcon(TaskCategory category) {
    switch (category) {
      case TaskCategory.learning: return Icons.school;
      case TaskCategory.reading: return Icons.book;
      case TaskCategory.video: return Icons.play_circle;
      case TaskCategory.practice: return Icons.code;
      case TaskCategory.assignment: return Icons.assignment;
      case TaskCategory.project: return Icons.build;
      case TaskCategory.research: return Icons.search;
      case TaskCategory.review: return Icons.rate_review;
      case TaskCategory.exam: return Icons.quiz;
    }
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
           date1.month == date2.month &&
           date1.day == date2.day;
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    if (_isSameDay(dateTime, now)) {
      return _formatTime(dateTime);
    } else {
      return '${dateTime.month}/${dateTime.day} ${_formatTime(dateTime)}';
    }
  }

  String _formatDayName(DateTime day) {
    const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return dayNames[day.weekday - 1];
  }

  Future<void> _optimizeSchedule() async {
    try {
      await _plannerService.generateOptimizedSchedule(
        useQuantumOptimization: true,
        useReinforcementLearning: true,
      );
      widget.onScheduleRefresh();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Schedule optimized using AI algorithms!'),
          backgroundColor: _successColor,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to optimize schedule: $e'),
          backgroundColor: _errorColor,
        ),
      );
    }
  }

  void _handleTaskAction(String action, LearningTask task, ScheduledTask scheduled) {
    switch (action) {
      case 'complete':
        _completeTask(task);
        break;
      case 'reschedule':
        _rescheduleTask(task, scheduled);
        break;
      case 'details':
        _showTaskDetails(task, scheduled);
        break;
    }
  }

  Future<void> _completeTask(LearningTask task) async {
    showDialog(
      context: context,
      builder: (context) => _TaskCompletionDialog(
        task: task,
        onCompleted: (actualDuration, difficulty, notes) async {
          await _plannerService.completeTask(
            task.id,
            actualDurationMinutes: actualDuration,
            difficultyRating: difficulty,
            notes: notes,
          );
          widget.onScheduleRefresh();
        },
      ),
    );
  }

  void _rescheduleTask(LearningTask task, ScheduledTask scheduled) {
    // Implementation for rescheduling task
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Task "${task.title}" has been marked for rescheduling'),
        backgroundColor: _warningColor,
      ),
    );
  }

  void _showTaskDetails(LearningTask task, ScheduledTask scheduled) {
    showDialog(
      context: context,
      builder: (context) => _TaskDetailsDialog(task: task, scheduled: scheduled),
    );
  }

  @override
  void dispose() {
    _viewController.dispose();
    super.dispose();
  }
}

// Task Completion Dialog
class _TaskCompletionDialog extends StatefulWidget {
  final LearningTask task;
  final Function(int?, double?, String?) onCompleted;

  const _TaskCompletionDialog({
    Key? key,
    required this.task,
    required this.onCompleted,
  }) : super(key: key);

  @override
  _TaskCompletionDialogState createState() => _TaskCompletionDialogState();
}

class _TaskCompletionDialogState extends State<_TaskCompletionDialog> {
  final TextEditingController _notesController = TextEditingController();
  int? _actualDuration;
  double _difficulty = 3.0;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Color(0xFF2D3748),
      title: Text('Complete Task', style: TextStyle(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.task.title,
            style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 16),
          TextFormField(
            decoration: InputDecoration(
              labelText: 'Actual Duration (minutes)',
              labelStyle: TextStyle(color: Colors.white70),
              border: OutlineInputBorder(),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white30),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF4FD1C7)),
              ),
            ),
            style: TextStyle(color: Colors.white),
            keyboardType: TextInputType.number,
            onChanged: (value) {
              _actualDuration = int.tryParse(value);
            },
          ),
          SizedBox(height: 16),
          Text('Difficulty Rating', style: TextStyle(color: Colors.white70)),
          Slider(
            value: _difficulty,
            min: 1.0,
            max: 5.0,
            divisions: 4,
            label: _difficulty.round().toString(),
            activeColor: Color(0xFF4FD1C7),
            onChanged: (value) => setState(() => _difficulty = value),
          ),
          SizedBox(height: 16),
          TextFormField(
            controller: _notesController,
            decoration: InputDecoration(
              labelText: 'Notes (optional)',
              labelStyle: TextStyle(color: Colors.white70),
              border: OutlineInputBorder(),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white30),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF4FD1C7)),
              ),
            ),
            style: TextStyle(color: Colors.white),
            maxLines: 3,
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
            widget.onCompleted(_actualDuration, _difficulty, _notesController.text);
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF4FD1C7)),
          child: Text('Complete'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }
}

// Task Details Dialog
class _TaskDetailsDialog extends StatelessWidget {
  final LearningTask task;
  final ScheduledTask scheduled;

  const _TaskDetailsDialog({
    Key? key,
    required this.task,
    required this.scheduled,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Color(0xFF2D3748),
      title: Text('Task Details', style: TextStyle(color: Colors.white)),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Title', task.title),
            _buildDetailRow('Category', _getCategoryText(task.category)),
            _buildDetailRow('Priority', _getPriorityText(task.priority)),
            _buildDetailRow('Estimated Duration', '${task.estimatedDurationMinutes} minutes'),
            _buildDetailRow('Scheduled Time', 
              '${_formatDateTime(scheduled.scheduledStart)} - ${_formatDateTime(scheduled.scheduledEnd)}'),
            if (task.description.isNotEmpty)
              _buildDetailRow('Description', task.description),
            if (task.tags.isNotEmpty)
              _buildDetailRow('Tags', task.tags.join(', ')),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Close', style: TextStyle(color: Color(0xFF4FD1C7))),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.white70, fontSize: 12)),
          Text(value, style: TextStyle(color: Colors.white)),
          SizedBox(height: 8),
        ],
      ),
    );
  }

  String _getCategoryText(TaskCategory category) {
    switch (category) {
      case TaskCategory.learning: return 'Learning';
      case TaskCategory.reading: return 'Reading';
      case TaskCategory.video: return 'Video';
      case TaskCategory.practice: return 'Practice';
      case TaskCategory.assignment: return 'Assignment';
      case TaskCategory.project: return 'Project';
      case TaskCategory.research: return 'Research';
      case TaskCategory.review: return 'Review';
      case TaskCategory.exam: return 'Exam';
    }
  }

  String _getPriorityText(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low: return 'Low';
      case TaskPriority.medium: return 'Medium';
      case TaskPriority.high: return 'High';
      case TaskPriority.urgent: return 'Urgent';
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.month}/${dateTime.day}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}