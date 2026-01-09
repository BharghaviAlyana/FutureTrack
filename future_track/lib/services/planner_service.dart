// Planner Service - Main orchestrator for AI-powered scheduling
import 'dart:async';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../models/planner_models.dart';
import 'quantum_scheduler.dart';
import 'reinforcement_learning_planner.dart';
import 'roadmap_planner_service.dart';

/// Main planner service that coordinates AI scheduling algorithms
class PlannerService {
  static PlannerService? _instance;
  static PlannerService get instance => _instance ??= PlannerService._();
  
  PlannerService._();

  final QuantumInspiredScheduler _quantumScheduler = QuantumInspiredScheduler();
  final ReinforcementLearningPlanner _rlPlanner = ReinforcementLearningPlanner();
  
  // In-memory caches for performance
  final Map<String, List<LearningTask>> _tasksCache = {};
  final Map<String, List<FreeTimeSlot>> _freeTimeSlotsCache = {};
  final Map<String, List<ScheduledTask>> _scheduleCache = {};
  
  Timer? _backgroundScheduler;
  Timer? _notificationScheduler;

  /// Initialize the planner service
  Future<void> initialize() async {
    print('🚀 Initializing AI Planner Service...');
    
    // Initialize roadmap integration
    RoadmapPlannerService().initialize();
    
    // Start background scheduling
    _startBackgroundScheduling();
    
    // Start notification monitoring
    _startNotificationMonitoring();
    
    print('✅ Planner Service initialized');
  }

  /// Add a new learning task
  Future<void> addTask(LearningTask task) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final taskRef = DatabaseService.instance.ref('planner/${user.uid}/tasks/${task.id}');
      await taskRef.set(task.toJson());
      
      // Update cache
      _tasksCache[user.uid]?.add(task);
      
      // Trigger immediate re-scheduling
      await _scheduleUserTasks(user.uid);
      
      print('✅ Task added: ${task.title}');
    } catch (e) {
      print('❌ Error adding task: $e');
      throw e;
    }
  }

  /// Update existing task
  Future<void> updateTask(LearningTask task) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final taskRef = DatabaseService.instance.ref('planner/${user.uid}/tasks/${task.id}');
      await taskRef.set(task.toJson());
      
      // Update cache
      var userTasks = _tasksCache[user.uid];
      if (userTasks != null) {
        var index = userTasks.indexWhere((t) => t.id == task.id);
        if (index != -1) {
          userTasks[index] = task;
        }
      }
      
      // Learn from task updates
      if (task.status == TaskStatus.completed && task.completedAt != null) {
        // Find the scheduled task for this completion
        var scheduledTasks = await getScheduledTasks();
        var scheduledTask = scheduledTasks.firstWhere(
          (st) => st.taskId == task.id,
          orElse: () => ScheduledTask(
            id: 'temp',
            taskId: task.id,
            scheduledStart: task.completedAt!,
            scheduledEnd: task.completedAt!,
            createdAt: DateTime.now(),
          ),
        );
        
        _rlPlanner.learnFromTaskOutcome(
          task: task,
          scheduledTask: scheduledTask,
          outcome: TaskScheduleStatus.completed,
          actualDuration: task.actualDurationMinutes,
          difficultyRating: task.difficultyRating,
        );
      }
      
      // Trigger re-scheduling if task status changed
      if (task.status != TaskStatus.completed) {
        await _scheduleUserTasks(user.uid);
      }
      
      print('✅ Task updated: ${task.title}');
    } catch (e) {
      print('❌ Error updating task: $e');
      throw e;
    }
  }

  /// Add free time slot
  Future<void> addFreeTimeSlot(FreeTimeSlot slot) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final slotRef = DatabaseService.instance.ref('planner/${user.uid}/freeTimeSlots/${slot.id}');
      await slotRef.set(slot.toJson());
      
      // Update cache
      _freeTimeSlotsCache[user.uid]?.add(slot);
      
      // Trigger re-scheduling with new availability
      await _scheduleUserTasks(user.uid);
      
      print('✅ Free time slot added: ${slot.startTime} - ${slot.endTime}');
    } catch (e) {
      print('❌ Error adding free time slot: $e');
      throw e;
    }
  }

  /// Get all tasks for current user
  Future<List<LearningTask>> getTasks() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Check cache first
      if (_tasksCache.containsKey(user.uid)) {
        return _tasksCache[user.uid]!;
      }

      final tasksRef = DatabaseService.instance.ref('planner/${user.uid}/tasks');
      final snapshot = await tasksRef.get();
      
      List<LearningTask> tasks = [];
      if (snapshot.exists && snapshot.value != null) {
        final tasksData = Map<String, dynamic>.from(snapshot.value as Map);
        tasks = tasksData.values
            .map((data) => LearningTask.fromJson(Map<String, dynamic>.from(data)))
            .toList();
      }
      
      // Cache results
      _tasksCache[user.uid] = tasks;
      
      return tasks;
    } catch (e) {
      print('❌ Error getting tasks: $e');
      return [];
    }
  }

  /// Get free time slots for current user
  Future<List<FreeTimeSlot>> getFreeTimeSlots() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Check cache first
      if (_freeTimeSlotsCache.containsKey(user.uid)) {
        return _freeTimeSlotsCache[user.uid]!;
      }

      final slotsRef = DatabaseService.instance.ref('planner/${user.uid}/freeTimeSlots');
      final snapshot = await slotsRef.get();
      
      List<FreeTimeSlot> slots = [];
      if (snapshot.exists && snapshot.value != null) {
        final slotsData = Map<String, dynamic>.from(snapshot.value as Map);
        slots = slotsData.values
            .map((data) => FreeTimeSlot.fromJson(Map<String, dynamic>.from(data)))
            .where((slot) => slot.isActive)
            .toList();
      }
      
      // Cache results
      _freeTimeSlotsCache[user.uid] = slots;
      
      return slots;
    } catch (e) {
      print('❌ Error getting free time slots: $e');
      return [];
    }
  }

  /// Get scheduled tasks for current user
  Future<List<ScheduledTask>> getScheduledTasks() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Check cache first
      if (_scheduleCache.containsKey(user.uid)) {
        return _scheduleCache[user.uid]!;
      }

      final scheduleRef = DatabaseService.instance.ref('planner/${user.uid}/schedule');
      final snapshot = await scheduleRef.get();
      
      List<ScheduledTask> schedule = [];
      if (snapshot.exists && snapshot.value != null) {
        final scheduleData = Map<String, dynamic>.from(snapshot.value as Map);
        schedule = scheduleData.values
            .map((data) => ScheduledTask.fromJson(Map<String, dynamic>.from(data)))
            .toList();
      }
      
      // Cache results
      _scheduleCache[user.uid] = schedule;
      
      return schedule;
    } catch (e) {
      print('❌ Error getting scheduled tasks: $e');
      return [];
    }
  }

  /// Generate optimized schedule using AI algorithms
  Future<List<ScheduledTask>> generateOptimizedSchedule({
    DateTime? startDate,
    DateTime? endDate,
    bool useQuantumOptimization = true,
    bool useReinforcementLearning = true,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      print('🧠 Generating AI-optimized schedule...');
      
      startDate ??= DateTime.now();
      endDate ??= startDate.add(Duration(days: 7));
      
      var tasks = await getTasks();
      var freeTimeSlots = await getFreeTimeSlots();
      
      // Filter to pending/rescheduled tasks only
      var pendingTasks = tasks.where((task) => 
        task.status == TaskStatus.notStarted || task.status == TaskStatus.inProgress
      ).toList();

      List<ScheduledTask> optimizedSchedule = [];

      if (useQuantumOptimization && pendingTasks.isNotEmpty) {
        // Use Quantum-Inspired Scheduling for global optimization
        optimizedSchedule = await _quantumScheduler.optimizeSchedule(
          tasks: pendingTasks,
          freeTimeSlots: freeTimeSlots,
          startDate: startDate,
          endDate: endDate,
        );
      }

      if (useReinforcementLearning) {
        // Apply Reinforcement Learning adjustments
        var recommendations = await _rlPlanner.generateRecommendations(
          tasks: pendingTasks,
          freeTimeSlots: freeTimeSlots,
          targetDate: startDate,
        );
        
        // Adjust schedule based on RL recommendations
        optimizedSchedule = _applyReinforcementLearningAdjustments(
          optimizedSchedule, recommendations
        );
      }

      // Save optimized schedule
      await _saveSchedule(optimizedSchedule);
      
      print('✅ Generated ${optimizedSchedule.length} scheduled tasks');
      return optimizedSchedule;
    } catch (e) {
      print('❌ Error generating schedule: $e');
      return [];
    }
  }

  /// Get AI insights for user
  Future<List<PlannerInsight>> getInsights() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Get RL-generated insights
      var personalizedInsights = _rlPlanner.generatePersonalizedInsights();
      
      // Add productivity insights
      var productivityInsights = await _generateProductivityInsights();
      
      var allInsights = [...personalizedInsights, ...productivityInsights];
      
      // Save insights to database
      for (var insight in allInsights) {
        final insightRef = DatabaseService.instance.ref('planner/${user.uid}/insights/${insight.id}');
        await insightRef.set(insight.toJson());
      }
      
      return allInsights;
    } catch (e) {
      print('❌ Error getting insights: $e');
      return [];
    }
  }

  /// Get tasks by status
  Future<List<LearningTask>> getTasksByStatus(TaskStatus status) async {
    var allTasks = await getTasks();
    return allTasks.where((task) => task.status == status).toList();
  }

  /// Get today's scheduled tasks
  Future<List<ScheduledTask>> getTodaysSchedule() async {
    var allScheduled = await getScheduledTasks();
    var today = DateTime.now();
    
    return allScheduled.where((scheduled) => 
      _isSameDay(scheduled.scheduledStart, today)
    ).toList()
    ..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));
  }

  /// Get this week's scheduled tasks
  Future<List<ScheduledTask>> getWeeksSchedule() async {
    var allScheduled = await getScheduledTasks();
    var now = DateTime.now();
    var startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    var endOfWeek = startOfWeek.add(Duration(days: 7));
    
    return allScheduled.where((scheduled) => 
      scheduled.scheduledStart.isAfter(startOfWeek) && 
      scheduled.scheduledStart.isBefore(endOfWeek)
    ).toList()
    ..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));
  }

  /// Mark task as completed
  Future<void> completeTask(String taskId, {
    int? actualDurationMinutes,
    double? difficultyRating,
    String? notes,
  }) async {
    var tasks = await getTasks();
    var task = tasks.firstWhere((t) => t.id == taskId);
    
    var updatedTask = task.copyWith(
      status: TaskStatus.completed,
      completedAt: DateTime.now(),
      actualDurationMinutes: actualDurationMinutes,
      difficultyRating: difficultyRating,
      notes: notes,
    );
    
    await updateTask(updatedTask);
  }

  /// Mark task as missed and reschedule
  Future<void> markTaskMissed(String taskId) async {
    var tasks = await getTasks();
    var task = tasks.firstWhere((t) => t.id == taskId);
    
    var updatedTask = task.copyWith(status: TaskStatus.cancelled);
    await updateTask(updatedTask);
    
    // Auto-reschedule the missed task
    await _rescheduleTask(task);
  }

  /// Clear all caches (useful for data refresh)
  void clearCaches() {
    _tasksCache.clear();
    _freeTimeSlotsCache.clear();
    _scheduleCache.clear();
  }

  /// Dispose resources
  void dispose() {
    _backgroundScheduler?.cancel();
    _notificationScheduler?.cancel();
    RoadmapPlannerService().dispose();
    clearCaches();
  }

  // Private methods

  Future<void> _scheduleUserTasks(String userId) async {
    try {
      print('📅 Auto-scheduling tasks for user: $userId');
      await generateOptimizedSchedule();
    } catch (e) {
      print('❌ Error in auto-scheduling: $e');
    }
  }

  List<ScheduledTask> _applyReinforcementLearningAdjustments(
    List<ScheduledTask> schedule,
    List<SchedulingRecommendation> recommendations,
  ) {
    var adjustedSchedule = List<ScheduledTask>.from(schedule);
    
    for (var recommendation in recommendations) {
      if (recommendation.confidence > 0.7) { // Only apply high-confidence adjustments
        var index = adjustedSchedule.indexWhere(
          (st) => st.taskId == recommendation.taskId
        );
        
        if (index != -1) {
          adjustedSchedule[index] = adjustedSchedule[index].copyWith(
            scheduledStart: recommendation.recommendedStart,
            scheduledEnd: recommendation.recommendedEnd,
            confidenceScore: recommendation.confidence,
          );
        }
      }
    }
    
    return adjustedSchedule;
  }

  Future<void> _saveSchedule(List<ScheduledTask> schedule) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final scheduleRef = DatabaseService.instance.ref('planner/${user.uid}/schedule');
    
    // Convert to map for Firebase
    Map<String, dynamic> scheduleMap = {};
    for (var task in schedule) {
      scheduleMap[task.id] = task.toJson();
    }
    
    await scheduleRef.set(scheduleMap);
    
    // Update cache
    _scheduleCache[user.uid] = schedule;
  }

  Future<void> _rescheduleTask(LearningTask task) async {
    print('🔄 Auto-rescheduling missed task: ${task.title}');
    
    var rescheduledTask = task.copyWith(
      status: TaskStatus.notStarted,
      // Increase priority slightly for missed tasks
      priority: _increasePriority(task.priority),
    );
    
    await updateTask(rescheduledTask);
  }

  TaskPriority _increasePriority(TaskPriority current) {
    switch (current) {
      case TaskPriority.low: return TaskPriority.medium;
      case TaskPriority.medium: return TaskPriority.high;
      case TaskPriority.high: return TaskPriority.urgent;
      case TaskPriority.urgent: return TaskPriority.urgent;
    }
  }

  Future<List<PlannerInsight>> _generateProductivityInsights() async {
    var insights = <PlannerInsight>[];
    var now = DateTime.now();
    
    // Get recent task completion data
    var tasks = await getTasks();
    var completedTasks = tasks.where((t) => t.status == TaskStatus.completed).toList();
    
    if (completedTasks.length >= 5) {
      // Weekly productivity insight
      var thisWeekCompleted = completedTasks.where((t) =>
        t.completedAt != null && 
        now.difference(t.completedAt!).inDays <= 7
      ).length;
      
      insights.add(PlannerInsight(
        id: 'insight_weekly_${now.millisecondsSinceEpoch}',
        type: PlannerInsightType.productivity,
        title: 'Weekly Productivity Report',
        description: 'You completed $thisWeekCompleted tasks this week. ${_getMotivationalMessage(thisWeekCompleted)}',
        data: {'weeklyCompleted': thisWeekCompleted},
        createdAt: now,
      ));
    }
    
    return insights;
  }

  String _getMotivationalMessage(int completedTasks) {
    if (completedTasks >= 20) return 'Outstanding productivity! 🔥';
    if (completedTasks >= 15) return 'Great work! Keep it up! ⭐';
    if (completedTasks >= 10) return 'Good progress! 👍';
    if (completedTasks >= 5) return 'Nice start! 💪';
    return 'Every step counts! 🌱';
  }

  void _startBackgroundScheduling() {
    _backgroundScheduler = Timer.periodic(Duration(hours: 6), (timer) async {
      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await _scheduleUserTasks(user.uid);
          await _checkForMissedTasks();
        }
      } catch (e) {
        print('❌ Background scheduling error: $e');
      }
    });
  }

  void _startNotificationMonitoring() {
    _notificationScheduler = Timer.periodic(Duration(minutes: 15), (timer) async {
      try {
        await _checkUpcomingTasks();
        await _sendFreeTimePrompts();
      } catch (e) {
        print('❌ Notification monitoring error: $e');
      }
    });
  }

  Future<void> _checkForMissedTasks() async {
    var scheduledTasks = await getScheduledTasks();
    var now = DateTime.now();
    
    for (var scheduled in scheduledTasks) {
      if (scheduled.status == TaskScheduleStatus.scheduled &&
          scheduled.scheduledEnd.isBefore(now)) {
        // Task is overdue
        await markTaskMissed(scheduled.taskId);
        
        // Create missed task notification
        await _createNotification(
          type: NotificationType.missedTask,
          title: 'Task Missed',
          message: 'You missed a scheduled task. It has been automatically rescheduled.',
          data: {'taskId': scheduled.taskId},
        );
      }
    }
  }

  Future<void> _checkUpcomingTasks() async {
    var scheduledTasks = await getTodaysSchedule();
    var now = DateTime.now();
    
    for (var scheduled in scheduledTasks) {
      var timeDiff = scheduled.scheduledStart.difference(now).inMinutes;
      
      // Send reminder 15 minutes before task
      if (timeDiff == 15) {
        var tasks = await getTasks();
        var task = tasks.firstWhere((t) => t.id == scheduled.taskId);
        
        await _createNotification(
          type: NotificationType.taskReminder,
          title: 'Task Starting Soon',
          message: '${task.title} starts in 15 minutes',
          data: {'taskId': task.id, 'scheduledTaskId': scheduled.id},
        );
      }
    }
  }

  Future<void> _sendFreeTimePrompts() async {
    var now = DateTime.now();
    var freeTimeSlots = await getFreeTimeSlots();
    
    // Check if current time matches any free time slot
    for (var slot in freeTimeSlots) {
      if (slot.weekdays.contains(now.weekday)) {
        var slotStart = DateTime(now.year, now.month, now.day, 
                               slot.startTime.hour, slot.startTime.minute);
        var slotEnd = DateTime(now.year, now.month, now.day,
                             slot.endTime.hour, slot.endTime.minute);
        
        if (now.isAfter(slotStart) && now.isBefore(slotEnd)) {
          // User is in a free time slot, check if they have tasks scheduled
          var todaysSchedule = await getTodaysSchedule();
          var currentTasks = todaysSchedule.where((st) =>
            now.isAfter(st.scheduledStart) && now.isBefore(st.scheduledEnd)
          ).toList();
          
          if (currentTasks.isEmpty) {
            // No scheduled task, suggest something productive
            await _createNotification(
              type: NotificationType.freeTimePrompt,
              title: 'Free Time Detected',
              message: 'You have some free time! Would you like to work on a pending task?',
              data: {'timeSlotId': slot.id},
            );
          }
        }
      }
    }
  }

  Future<void> _createNotification({
    required NotificationType type,
    required String title,
    required String message,
    Map<String, dynamic>? data,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      var notification = PlannerNotification(
        id: 'notif_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(1000)}',
        type: type,
        title: title,
        message: message,
        data: data,
        scheduledTime: DateTime.now(),
        sentAt: DateTime.now(),
      );

      final notifRef = DatabaseService.instance.ref('planner/${user.uid}/notifications/${notification.id}');
      await notifRef.set(notification.toJson());
      
      print('📧 Notification sent: $title');
    } catch (e) {
      print('❌ Error creating notification: $e');
    }
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
           date1.month == date2.month &&
           date1.day == date2.day;
  }
}