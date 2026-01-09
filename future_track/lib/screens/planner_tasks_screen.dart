// Planner Tasks Screen - Manage learning tasks
import 'package:flutter/material.dart';
import '../models/planner_models.dart';
import '../services/planner_service.dart';
import '../services/roadmap_planner_service.dart';

class PlannerTasksScreen extends StatefulWidget {
  final List<LearningTask> tasks;
  final Function(LearningTask) onTaskAdded;
  final Function(LearningTask) onTaskUpdated;
  final Function(String) onTaskDeleted;

  const PlannerTasksScreen({
    Key? key,
    required this.tasks,
    required this.onTaskAdded,
    required this.onTaskUpdated,
    required this.onTaskDeleted,
  }) : super(key: key);

  @override
  _PlannerTasksScreenState createState() => _PlannerTasksScreenState();
}

class _PlannerTasksScreenState extends State<PlannerTasksScreen>
    with SingleTickerProviderStateMixin {
  late TabController _filterController;
  int _filterIndex = 0; // 0 = All, 1 = Pending, 2 = Completed, 3 = Missed
  List<LearningTask> _filteredTasks = [];
  String _searchQuery = '';
  
  final TextEditingController _searchController = TextEditingController();
  final PlannerService _plannerService = PlannerService.instance;
  final RoadmapPlannerService _roadmapService = RoadmapPlannerService();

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
    _filterController = TabController(length: 5, vsync: this);
    _updateFilteredTasks();
  }

  @override
  void didUpdateWidget(PlannerTasksScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tasks != oldWidget.tasks) {
      _updateFilteredTasks();
    }
  }

  void _updateFilteredTasks() {
    List<LearningTask> filtered = List.from(widget.tasks);
    
    // Apply status filter
    switch (_filterIndex) {
      case 1: // Pending
        filtered = filtered.where((task) => 
          task.status == TaskStatus.notStarted || task.status == TaskStatus.inProgress).toList();
        break;
      case 2: // Completed
        filtered = filtered.where((task) => task.status == TaskStatus.completed).toList();
        break;
      case 3: // Cancelled
        filtered = filtered.where((task) => task.status == TaskStatus.cancelled).toList();
        break;
      case 4: // Roadmap
        filtered = filtered.where((task) => task.isRoadmapTask).toList();
        break;
      // case 0: All tasks (no filtering)
    }
    
    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((task) =>
        task.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        task.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        task.tags.any((tag) => tag.toLowerCase().contains(_searchQuery.toLowerCase()))
      ).toList();
    }
    
    // Sort by priority and due date
    filtered.sort((a, b) {
      final priorityComparison = _getPriorityValue(b.priority).compareTo(_getPriorityValue(a.priority));
      if (priorityComparison != 0) return priorityComparison;
      
      if (a.dueDate != null && b.dueDate != null) {
        return a.dueDate!.compareTo(b.dueDate!);
      } else if (a.dueDate != null) {
        return -1;
      } else if (b.dueDate != null) {
        return 1;
      }
      
      return a.createdAt.compareTo(b.createdAt);
    });
    
    setState(() {
      _filteredTasks = filtered;
    });
  }

  int _getPriorityValue(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low: return 1;
      case TaskPriority.medium: return 2;
      case TaskPriority.high: return 3;
      case TaskPriority.urgent: return 4;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Column(
        children: [
          _buildHeader(),
          _buildSearchAndFilter(),
          _buildFilterTabs(),
          Expanded(child: _buildTasksList()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _accentColor,
        onPressed: _showAddTaskDialog,
        icon: Icon(Icons.add),
        label: Text('Add Task'),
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
                  'Learning Tasks',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${widget.tasks.length} total tasks',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                onPressed: _syncRoadmapTasks,
                icon: Icon(Icons.sync, color: Colors.purple[300]),
                tooltip: 'Sync Roadmap Tasks',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.purple.withOpacity(0.2),
                ),
              ),
              SizedBox(width: 12),
              _buildTaskStats(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTaskStats() {
    final pendingCount = widget.tasks.where((t) => t.status == TaskStatus.pending).length;
    final completedCount = widget.tasks.where((t) => t.status == TaskStatus.completed).length;
    final missedCount = widget.tasks.where((t) => t.status == TaskStatus.missed).length;

    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildStatItem('Pending', pendingCount, _warningColor),
              SizedBox(width: 16),
              _buildStatItem('Done', completedCount, _successColor),
            ],
          ),
          if (missedCount > 0) ...[
            SizedBox(height: 8),
            _buildStatItem('Missed', missedCount, _errorColor),
          ],
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          '$count',
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchAndFilter() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search tasks...',
                hintStyle: TextStyle(color: Colors.white54),
                prefixIcon: Icon(Icons.search, color: _accentColor),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, color: Colors.white54),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                          _updateFilteredTasks();
                        },
                      )
                    : null,
                filled: true,
                fillColor: _surfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (query) {
                setState(() => _searchQuery = query);
                _updateFilteredTasks();
              },
            ),
          ),
          SizedBox(width: 12),
          PopupMenuButton<String>(
            icon: Icon(Icons.sort, color: _accentColor),
            color: _primaryColor,
            onSelected: _handleSortOption,
            itemBuilder: (context) => [
              PopupMenuItem(value: 'priority', child: Text('Sort by Priority', style: TextStyle(color: Colors.white))),
              PopupMenuItem(value: 'dueDate', child: Text('Sort by Due Date', style: TextStyle(color: Colors.white))),
              PopupMenuItem(value: 'created', child: Text('Sort by Created', style: TextStyle(color: Colors.white))),
              PopupMenuItem(value: 'title', child: Text('Sort by Title', style: TextStyle(color: Colors.white))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs() {
    final counts = [
      widget.tasks.length,
      widget.tasks.where((t) => t.status == TaskStatus.notStarted || t.status == TaskStatus.inProgress).length,
      widget.tasks.where((t) => t.status == TaskStatus.completed).length,
      widget.tasks.where((t) => t.status == TaskStatus.cancelled).length,
      widget.tasks.where((t) => t.isRoadmapTask).length,
    ];

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _filterController,
        onTap: (index) {
          setState(() => _filterIndex = index);
          _updateFilteredTasks();
        },
        indicator: BoxDecoration(
          color: _accentColor,
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        tabs: [
          _buildFilterTab('All', counts[0], Icons.list),
          _buildFilterTab('Pending', counts[1], Icons.pending_actions),
          _buildFilterTab('Done', counts[2], Icons.check_circle),
          _buildFilterTab('Cancelled', counts[3], Icons.cancel),
          _buildFilterTab('Roadmap', counts[4], Icons.map),
        ],
      ),
    );
  }

  Widget _buildFilterTab(String label, int count, IconData icon) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          SizedBox(width: 4),
          Text('$label ($count)', style: TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildTasksList() {
    if (_filteredTasks.isEmpty) {
      return _buildEmptyState();
    }

    return Container(
      margin: EdgeInsets.all(16),
      child: ListView.builder(
        itemCount: _filteredTasks.length,
        itemBuilder: (context, index) {
          return _buildTaskCard(_filteredTasks[index]);
        },
      ),
    );
  }

  Widget _buildTaskCard(LearningTask task) {
    final isOverdue = task.deadline != null && 
                     task.deadline!.isBefore(DateTime.now()) &&
                     task.status != TaskStatus.completed;
                     
    final isRoadmapTask = task.isRoadmapTask;

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isOverdue ? _errorColor : 
                 isRoadmapTask ? Colors.purple.withOpacity(0.5) :
                 _getPriorityColor(task.priority).withOpacity(0.3),
          width: isOverdue ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          // Roadmap indicator banner
          if (isRoadmapTask)
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.purple.withOpacity(0.2),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.route, color: Colors.purple[300], size: 14),
                  SizedBox(width: 4),
                  Text(
                    'Roadmap: ${task.careerPath ?? 'Unknown Career'}',
                    style: TextStyle(
                      color: Colors.purple[300],
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (task.roadmapStepIndex != null)
                    Text(
                      ' - Step ${task.roadmapStepIndex! + 1}',
                      style: TextStyle(
                        color: Colors.purple[300],
                        fontSize: 11,
                      ),
                    ),
                  Spacer(),
                  Icon(Icons.school, color: Colors.purple[300], size: 14),
                ],
              ),
            ),
          
          ListTile(
            leading: Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isRoadmapTask ? Colors.purple : _getPriorityColor(task.priority),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                isRoadmapTask ? Icons.map : _getTaskIcon(task.category),
                color: Colors.white,
                size: 20,
              ),
            ),
            title: Text(
              task.title,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                decoration: task.status == TaskStatus.completed 
                    ? TextDecoration.lineThrough 
                    : null,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (task.description.isNotEmpty) ...[
                  SizedBox(height: 4),
                  Text(
                    task.description,
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                
                // Show roadmap project info if available
                if (isRoadmapTask && task.roadmapProjectData != null) ...[
                  SizedBox(height: 6),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.purple.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '📝 Project: ${task.roadmapProjectData!['title'] ?? 'Learning Project'}',
                      style: TextStyle(
                        color: Colors.purple[300],
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
                
                SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _buildTaskChip(
                      icon: Icons.access_time,
                      label: '${task.estimatedMinutes}m',
                      color: _accentColor,
                    ),
                    _buildTaskChip(
                      icon: Icons.flag,
                      label: _getPriorityText(task.priority),
                      color: _getPriorityColor(task.priority),
                    ),
                    if (task.deadline != null)
                      _buildTaskChip(
                        icon: Icons.calendar_today,
                        label: _formatDueDate(task.deadline!),
                        color: isOverdue ? _errorColor : Colors.blue,
                      ),
                    if (isRoadmapTask)
                      _buildTaskChip(
                        icon: Icons.star,
                        label: 'Roadmap',
                        color: Colors.purple,
                      ),
                  ],
                ),
                
                // Show subtasks count if available
                if (task.subtasks.isNotEmpty) ...[
                  SizedBox(height: 6),
                  Text(
                    '📋 ${task.subtasks.length} subtasks',
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildStatusIcon(task.status),
                SizedBox(width: 8),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: Colors.white70),
                  color: _primaryColor,
                  onSelected: (value) => _handleTaskAction(value, task),
                  itemBuilder: (context) => _buildTaskMenuItems(task),
                ),
              ],
            ),
          ),
          if (task.tags.isNotEmpty)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: task.tags.map((tag) => _buildTag(tag)).toList(),
              ),
            ),
          if (isOverdue)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: _errorColor.withOpacity(0.1),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning, color: _errorColor, size: 16),
                  SizedBox(width: 8),
                  Text(
                    'Task is overdue!',
                    style: TextStyle(
                      color: _errorColor,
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

  Widget _buildTaskChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 10),
          SizedBox(width: 2),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String tag) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _accentColor.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '#$tag',
        style: TextStyle(
          color: _accentColor,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _buildStatusIcon(TaskStatus status) {
    switch (status) {
      case TaskStatus.notStarted:
        return Icon(Icons.radio_button_unchecked, color: Colors.grey, size: 16);
      case TaskStatus.inProgress:
        return Icon(Icons.play_circle, color: Colors.blue, size: 16);
      case TaskStatus.pending:
        return Icon(Icons.pending, color: _warningColor, size: 16);
      case TaskStatus.completed:
        return Icon(Icons.check_circle, color: _successColor, size: 16);
      case TaskStatus.cancelled:
        return Icon(Icons.cancel, color: Colors.grey, size: 16);
      case TaskStatus.onHold:
        return Icon(Icons.pause_circle, color: Colors.orange, size: 16);
      case TaskStatus.missed:
        return Icon(Icons.error, color: _errorColor, size: 16);
      case TaskStatus.rescheduled:
        return Icon(Icons.schedule, color: Colors.orange, size: 16);
    }
  }

  Widget _buildEmptyState() {
    String title = 'No tasks found';
    String description = 'Start by adding your first learning task!';
    IconData icon = Icons.task;

    switch (_filterIndex) {
      case 1: // Pending
        title = 'No pending tasks';
        description = 'All caught up! Add new tasks or check completed ones.';
        icon = Icons.check_circle;
        break;
      case 2: // Completed
        title = 'No completed tasks yet';
        description = 'Complete some tasks to see them here.';
        icon = Icons.emoji_events;
        break;
      case 3: // Missed
        title = 'No missed tasks';
        description = 'Great! You\'re staying on top of your schedule.';
        icon = Icons.sentiment_very_satisfied;
        break;
    }

    if (_searchQuery.isNotEmpty) {
      title = 'No results for "$_searchQuery"';
      description = 'Try different keywords or clear the search.';
      icon = Icons.search_off;
    }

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
          if (_filterIndex == 0 || (_searchQuery.isEmpty && _filteredTasks.isEmpty)) ...[
            SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _showAddTaskDialog,
              icon: Icon(Icons.add),
              label: Text('Add Your First Task'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _accentColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<PopupMenuEntry<String>> _buildTaskMenuItems(LearningTask task) {
    List<PopupMenuEntry<String>> items = [];

    if (task.status == TaskStatus.pending) {
      items.addAll([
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
      ]);
    }

    items.addAll([
      PopupMenuItem(
        value: 'edit',
        child: Row(
          children: [
            Icon(Icons.edit, color: _accentColor, size: 16),
            SizedBox(width: 8),
            Text('Edit Task', style: TextStyle(color: Colors.white)),
          ],
        ),
      ),
      PopupMenuItem(
        value: 'duplicate',
        child: Row(
          children: [
            Icon(Icons.copy, color: Colors.blue, size: 16),
            SizedBox(width: 8),
            Text('Duplicate', style: TextStyle(color: Colors.white)),
          ],
        ),
      ),
      PopupMenuItem(
        value: 'delete',
        child: Row(
          children: [
            Icon(Icons.delete, color: _errorColor, size: 16),
            SizedBox(width: 8),
            Text('Delete', style: TextStyle(color: Colors.white)),
          ],
        ),
      ),
    ]);

    return items;
  }

  // Helper Methods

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
      case TaskPriority.medium: return 'Med';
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

  String _formatDueDate(DateTime dueDate) {
    final now = DateTime.now();
    final difference = dueDate.difference(now).inDays;

    if (difference < 0) {
      return 'Overdue';
    } else if (difference == 0) {
      return 'Today';
    } else if (difference == 1) {
      return 'Tomorrow';
    } else if (difference < 7) {
      return '${difference}d';
    } else {
      return '${dueDate.month}/${dueDate.day}';
    }
  }

  void _handleSortOption(String option) {
    setState(() {
      switch (option) {
        case 'priority':
          _filteredTasks.sort((a, b) => 
            _getPriorityValue(b.priority).compareTo(_getPriorityValue(a.priority)));
          break;
        case 'dueDate':
          _filteredTasks.sort((a, b) {
            if (a.dueDate == null && b.dueDate == null) return 0;
            if (a.dueDate == null) return 1;
            if (b.dueDate == null) return -1;
            return a.dueDate!.compareTo(b.dueDate!);
          });
          break;
        case 'created':
          _filteredTasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          break;
        case 'title':
          _filteredTasks.sort((a, b) => a.title.compareTo(b.title));
          break;
      }
    });
  }

  void _handleTaskAction(String action, LearningTask task) {
    switch (action) {
      case 'complete':
        _completeTask(task);
        break;
      case 'reschedule':
        _rescheduleTask(task);
        break;
      case 'edit':
        _showEditTaskDialog(task);
        break;
      case 'duplicate':
        _duplicateTask(task);
        break;
      case 'delete':
        _deleteTask(task);
        break;
    }
  }

  void _showAddTaskDialog() {
    showDialog(
      context: context,
      builder: (context) => _TaskFormDialog(
        onTaskSaved: widget.onTaskAdded,
      ),
    );
  }

  void _showEditTaskDialog(LearningTask task) {
    showDialog(
      context: context,
      builder: (context) => _TaskFormDialog(
        task: task,
        onTaskSaved: widget.onTaskUpdated,
      ),
    );
  }

  Future<void> _completeTask(LearningTask task) async {
    try {
      await _plannerService.completeTask(task.id);
      widget.onTaskUpdated(task.copyWith(
        status: TaskStatus.completed,
        completedAt: DateTime.now(),
      ));
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Task completed! 🎉'),
          backgroundColor: _successColor,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to complete task: $e'),
          backgroundColor: _errorColor,
        ),
      );
    }
  }

  void _rescheduleTask(LearningTask task) {
    // Mark task for rescheduling
    widget.onTaskUpdated(task.copyWith(status: TaskStatus.rescheduled));
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Task marked for rescheduling'),
        backgroundColor: _warningColor,
      ),
    );
  }

  void _duplicateTask(LearningTask task) {
    final duplicatedTask = task.copyWith(
      id: 'task_${DateTime.now().millisecondsSinceEpoch}',
      title: '${task.title} (Copy)',
      status: TaskStatus.pending,
      createdAt: DateTime.now(),
      completedAt: null,
    );
    
    widget.onTaskAdded(duplicatedTask);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Task duplicated successfully'),
        backgroundColor: _accentColor,
      ),
    );
  }

  void _deleteTask(LearningTask task) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _surfaceColor,
        title: Text('Delete Task', style: TextStyle(color: Colors.white)),
        content: Text(
          'Are you sure you want to delete "${task.title}"? This action cannot be undone.',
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
              widget.onTaskDeleted(task.id);
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Task deleted'),
                  backgroundColor: _errorColor,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: _errorColor),
            child: Text('Delete'),
          ),
        ],
      ),
    );
  }

  /// Sync roadmap tasks from all career paths
  Future<void> _syncRoadmapTasks() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Text('Syncing roadmap tasks...'),
            ],
          ),
          backgroundColor: Colors.blue,
        ),
      );

      // Note: In a real implementation, you'd get the user's active career paths
      // For now, we'll show a message about manual sync from roadmap screen
      await Future.delayed(Duration(seconds: 1));
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Visit your career roadmap to sync specific tasks'),
          backgroundColor: Colors.green,
          action: SnackBarAction(
            label: 'Go to Roadmap',
            textColor: Colors.white,
            onPressed: () {
              // Navigate to career paths or roadmap
              Navigator.of(context).pushNamed('/career-paths');
            },
          ),
        ),
      );
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error syncing roadmap tasks'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _filterController.dispose();
    _searchController.dispose();
    super.dispose();
  }
}

// Task Form Dialog for Add/Edit
class _TaskFormDialog extends StatefulWidget {
  final LearningTask? task;
  final Function(LearningTask) onTaskSaved;

  const _TaskFormDialog({
    Key? key,
    this.task,
    required this.onTaskSaved,
  }) : super(key: key);

  @override
  _TaskFormDialogState createState() => _TaskFormDialogState();
}

class _TaskFormDialogState extends State<_TaskFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _tagsController = TextEditingController();
  
  TaskCategory _category = TaskCategory.reading;
  TaskPriority _priority = TaskPriority.medium;
  int _estimatedDuration = 30;
  DateTime? _dueDate;
  
  final Color _surfaceColor = Color(0xFF2D3748);
  final Color _accentColor = Color(0xFF4FD1C7);

  @override
  void initState() {
    super.initState();
    if (widget.task != null) {
      _titleController.text = widget.task!.title;
      _descriptionController.text = widget.task!.description;
      _tagsController.text = widget.task!.tags.join(', ');
      _category = widget.task!.category;
      _priority = widget.task!.priority;
      _estimatedDuration = widget.task!.estimatedDurationMinutes;
      _dueDate = widget.task!.dueDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: EdgeInsets.all(24),
        constraints: BoxConstraints(maxWidth: 500, maxHeight: 600),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.task != null ? 'Edit Task' : 'Add New Task',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 24),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildTextField(
                        controller: _titleController,
                        label: 'Task Title',
                        validator: (value) => value?.isEmpty ?? true ? 'Title is required' : null,
                      ),
                      SizedBox(height: 16),
                      _buildTextField(
                        controller: _descriptionController,
                        label: 'Description (optional)',
                        maxLines: 3,
                      ),
                      SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(child: _buildCategoryDropdown()),
                          SizedBox(width: 16),
                          Expanded(child: _buildPriorityDropdown()),
                        ],
                      ),
                      SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(child: _buildDurationSlider()),
                          SizedBox(width: 16),
                          Expanded(child: _buildDueDatePicker()),
                        ],
                      ),
                      SizedBox(height: 16),
                      _buildTextField(
                        controller: _tagsController,
                        label: 'Tags (comma-separated)',
                        hint: 'e.g. math, homework, urgent',
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Cancel', style: TextStyle(color: Colors.white70)),
                  ),
                  SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: _saveTask,
                    style: ElevatedButton.styleFrom(backgroundColor: _accentColor),
                    child: Text(widget.task != null ? 'Update' : 'Add Task'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      style: TextStyle(color: Colors.white),
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(color: Colors.white70),
        hintStyle: TextStyle(color: Colors.white54),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.white30),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: _accentColor),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<TaskCategory>(
      value: _category,
      style: TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: 'Category',
        labelStyle: TextStyle(color: Colors.white70),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.white30),
        ),
      ),
      dropdownColor: _surfaceColor,
      items: TaskCategory.values.map((category) {
        return DropdownMenuItem(
          value: category,
          child: Text(_getCategoryText(category), style: TextStyle(color: Colors.white)),
        );
      }).toList(),
      onChanged: (value) => setState(() => _category = value!),
    );
  }

  Widget _buildPriorityDropdown() {
    return DropdownButtonFormField<TaskPriority>(
      value: _priority,
      style: TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: 'Priority',
        labelStyle: TextStyle(color: Colors.white70),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.white30),
        ),
      ),
      dropdownColor: _surfaceColor,
      items: TaskPriority.values.map((priority) {
        return DropdownMenuItem(
          value: priority,
          child: Text(_getPriorityText(priority), style: TextStyle(color: Colors.white)),
        );
      }).toList(),
      onChanged: (value) => setState(() => _priority = value!),
    );
  }

  Widget _buildDurationSlider() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Duration: ${_estimatedDuration} minutes',
          style: TextStyle(color: Colors.white70),
        ),
        Slider(
          value: _estimatedDuration.toDouble(),
          min: 15,
          max: 240,
          divisions: 15,
          activeColor: _accentColor,
          onChanged: (value) => setState(() => _estimatedDuration = value.round()),
        ),
      ],
    );
  }

  Widget _buildDueDatePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Due Date',
          style: TextStyle(color: Colors.white70),
        ),
        SizedBox(height: 8),
        OutlinedButton(
          onPressed: _pickDueDate,
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: Colors.white30),
          ),
          child: Text(
            _dueDate != null 
                ? '${_dueDate!.month}/${_dueDate!.day}/${_dueDate!.year}'
                : 'Select Date',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now().add(Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
    );
    
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  void _saveTask() {
    if (!_formKey.currentState!.validate()) return;

    final tags = _tagsController.text.split(',')
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList();

    final task = widget.task?.copyWith(
      title: _titleController.text,
      description: _descriptionController.text,
      category: _category,
      priority: _priority,
      estimatedMinutes: _estimatedDuration,
      deadline: _dueDate,
      tags: tags,
    ) ?? LearningTask(
      id: 'task_${DateTime.now().millisecondsSinceEpoch}',
      title: _titleController.text,
      description: _descriptionController.text,
      category: _category,
      priority: _priority,
      estimatedMinutes: _estimatedDuration,
      deadline: _dueDate,
      tags: tags,
      status: TaskStatus.pending,
      createdAt: DateTime.now(),
    );

    widget.onTaskSaved(task);
    Navigator.pop(context);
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

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _tagsController.dispose();
    super.dispose();
  }
}