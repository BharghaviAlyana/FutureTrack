import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/planner_models.dart';
import '../services/database_service.dart';
import '../services/planner_service.dart';

/// Service to integrate roadmap steps with the AI-powered planner
/// Handles bidirectional sync between roadmap progress and planner tasks
class RoadmapPlannerService {
  static final RoadmapPlannerService _instance = RoadmapPlannerService._internal();
  factory RoadmapPlannerService() => _instance;
  RoadmapPlannerService._internal();

  // Remove circular dependency - access PlannerService only when needed
  StreamSubscription<User?>? _authSubscription;

  /// Convert roadmap step to planner LearningTask
  LearningTask convertRoadmapToTask({
    required String roadmapId,
    required int stepIndex,
    required Map<String, dynamic> stepData,
    required String careerPath,
  }) {
    final now = DateTime.now();
    
    // Calculate estimated duration based on step duration string
    int estimatedMinutes = _parseDurationString(stepData['duration'] ?? '2-3 months');
    
    // Determine priority from step data
    TaskPriority priority = _parseTaskPriority(stepData['priority'] ?? 'medium');
    
    // Create mini-tasks from roadmap mini tasks
    List<String> subtasks = [];
    if (stepData['miniTasks'] is List) {
      subtasks = (stepData['miniTasks'] as List).cast<String>();
    }
    
    // Add project requirements as additional subtasks
    if (stepData['project'] is Map) {
      final project = stepData['project'] as Map;
      if (project['requirements'] is List) {
        subtasks.addAll((project['requirements'] as List).cast<String>());
      }
    }
    
    return LearningTask(
      id: 'roadmap_${roadmapId}_${stepIndex}',
      title: stepData['title'] ?? 'Roadmap Step ${stepIndex + 1}',
      description: stepData['description'] ?? '',
      estimatedMinutes: estimatedMinutes,
      priority: priority,
      category: TaskCategory.learning,
      tags: _extractTags(stepData),
      subtasks: subtasks,
      resources: _extractResources(stepData),
      createdAt: now,
      // Store roadmap-specific metadata
      metadata: {
        'isRoadmapTask': true,
        'roadmapId': roadmapId,
        'stepIndex': stepIndex,
        'careerPath': careerPath,
        'originalDuration': stepData['duration'],
        'skills': stepData['skills'],
        'project': stepData['project'],
        'roadmapPriority': stepData['priority'],
      },
    );
  }

  /// Sync roadmap steps to planner tasks for a specific career
  Future<void> syncRoadmapToPlanner({
    required String careerPath,
    required List<Map<String, dynamic>> roadmapSteps,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userId = user.uid;
      final roadmapId = careerPath.toLowerCase().replaceAll(' ', '_');
      
      // Get existing planner tasks to check for duplicates
      final existingTasks = await PlannerService.instance.getTasks();
      final roadmapTaskIds = existingTasks
          .where((task) => task.metadata?['roadmapId'] == roadmapId)
          .map((task) => task.id)
          .toSet();

      // Convert roadmap steps to planner tasks
      for (int i = 0; i < roadmapSteps.length; i++) {
        final stepData = roadmapSteps[i];
        final taskId = 'roadmap_${roadmapId}_$i';
        
        // Skip if task already exists
        if (roadmapTaskIds.contains(taskId)) {
          continue;
        }

        final plannerTask = convertRoadmapToTask(
          roadmapId: roadmapId,
          stepIndex: i,
          stepData: stepData,
          careerPath: careerPath,
        );

        // Add task to planner
        await PlannerService.instance.addTask(plannerTask);
        
        print('✅ Synced roadmap step "${ stepData['title']}" to planner');
      }
      
      print('✅ Completed roadmap to planner sync for $careerPath');
      
    } catch (e) {
      print('❌ Error syncing roadmap to planner: $e');
      throw e;
    }
  }

  /// Sync roadmap completion status from Firebase to planner
  Future<void> syncRoadmapProgressToPlanner({
    required String careerPath,
    required Set<int> completedSteps,
    required Map<int, String> submittedLinks,
    required Map<int, int> projectRatings,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final roadmapId = careerPath.toLowerCase().replaceAll(' ', '_');
      
      // Get existing planner tasks
      final existingTasks = await PlannerService.instance.getTasks();
      
      for (final task in existingTasks) {
        if (task.metadata?['roadmapId'] != roadmapId) continue;
        
        final stepIndex = task.metadata?['stepIndex'] as int?;
        if (stepIndex == null) continue;
        
        // Update task completion based on roadmap progress
        TaskStatus newStatus = task.status;
        
        if (completedSteps.contains(stepIndex)) {
          newStatus = TaskStatus.completed;
        } else if (submittedLinks.containsKey(stepIndex)) {
          newStatus = TaskStatus.inProgress;
        }
        
        // Update task if status changed
        if (newStatus != task.status) {
          final updatedTask = task.copyWith(
            status: newStatus,
            completedAt: newStatus == TaskStatus.completed ? DateTime.now() : null,
            metadata: {
              ...task.metadata ?? {},
              'submittedLink': submittedLinks[stepIndex],
              'projectRating': projectRatings[stepIndex],
            },
          );
          
          await PlannerService.instance.updateTask(updatedTask);
          
          print('✅ Updated planner task status: ${task.title} -> $newStatus');
        }
      }
      
    } catch (e) {
      print('❌ Error syncing roadmap progress to planner: $e');
    }
  }

  /// Sync planner task completion back to roadmap
  Future<void> syncPlannerCompletionToRoadmap({
    required String careerPath,
    required LearningTask completedTask,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Check if this is a roadmap task
      if (completedTask.metadata?['isRoadmapTask'] != true) return;
      
      final roadmapId = completedTask.metadata?['roadmapId'] as String?;
      final stepIndex = completedTask.metadata?['stepIndex'] as int?;
      
      if (roadmapId == null || stepIndex == null) return;
      
      // Update roadmap progress in Firebase
      final userId = user.uid;
      final careerKey = careerPath.toLowerCase().replaceAll(' ', '_');
      final progressRef = DatabaseService.instance.ref('user_progress/$userId/$careerKey');
      
      // Get current progress
      final snapshot = await progressRef.get();
      Map<String, dynamic> progressData = {};
      
      if (snapshot.exists && snapshot.value != null) {
        progressData = Map<String, dynamic>.from(
          (snapshot.value as Map).cast<String, dynamic>()
        );
      }
      
      // Update completed steps
      List<int> completedSteps = [];
      if (progressData['completedSteps'] is List) {
        completedSteps = List<int>.from(progressData['completedSteps']);
      }
      
      if (!completedSteps.contains(stepIndex)) {
        completedSteps.add(stepIndex);
        
        // Update progress data
        progressData.addAll({
          'completedSteps': completedSteps,
          'lastUpdated': DateTime.now().millisecondsSinceEpoch,
          'syncedFromPlanner': true,
        });
        
        await progressRef.set(progressData);
        
        print('✅ Synced planner completion to roadmap: step $stepIndex');
      }
      
    } catch (e) {
      print('❌ Error syncing planner completion to roadmap: $e');
    }
  }

  /// Get roadmap tasks from planner for a specific career
  Future<List<LearningTask>> getRoadmapTasksFromPlanner(String careerPath) async {
    try {
      final tasks = await PlannerService.instance.getTasks();
      final roadmapId = careerPath.toLowerCase().replaceAll(' ', '_');
      
      return tasks.where((task) => 
        task.metadata?['roadmapId'] == roadmapId
      ).toList();
      
    } catch (e) {
      print('❌ Error getting roadmap tasks from planner: $e');
      return [];
    }
  }

  /// Schedule roadmap tasks in available free time
  Future<void> scheduleRoadmapTasksInFreeTime({
    required String careerPath,
    List<DateTime>? preferredTimes,
  }) async {
    try {
      final roadmapTasks = await getRoadmapTasksFromPlanner(careerPath);
      final pendingTasks = roadmapTasks.where((task) => 
        task.status == TaskStatus.notStarted || task.status == TaskStatus.inProgress
      ).toList();
      
      if (pendingTasks.isEmpty) {
        print('✅ No pending roadmap tasks to schedule');
        return;
      }
      
      // Use AI planner to schedule tasks in free time
      await PlannerService.instance.generateOptimizedSchedule();
      
      print('✅ Scheduled ${pendingTasks.length} roadmap tasks in available time slots');
      
    } catch (e) {
      print('❌ Error scheduling roadmap tasks: $e');
    }
  }

  /// Helper methods
  
  int _parseDurationString(String duration) {
    // Convert duration strings like "2-3 months" to estimated minutes
    final cleanDuration = duration.toLowerCase();
    
    if (cleanDuration.contains('week')) {
      return 7 * 24 * 60; // 7 days in minutes
    } else if (cleanDuration.contains('month')) {
      return 30 * 24 * 60; // 30 days in minutes
    } else if (cleanDuration.contains('day')) {
      return 24 * 60; // 1 day in minutes
    } else if (cleanDuration.contains('hour')) {
      final hours = RegExp(r'(\d+)').firstMatch(cleanDuration)?.group(1);
      return (int.tryParse(hours ?? '2') ?? 2) * 60;
    }
    
    return 2 * 60; // Default 2 hours
  }

  TaskPriority _parseTaskPriority(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
      case 'urgent':
        return TaskPriority.high;
      case 'low':
        return TaskPriority.low;
      case 'medium':
      default:
        return TaskPriority.medium;
    }
  }

  List<String> _extractTags(Map<String, dynamic> stepData) {
    List<String> tags = ['roadmap'];
    
    // Add skills as tags
    if (stepData['skills'] is List) {
      tags.addAll((stepData['skills'] as List).cast<String>());
    }
    
    // Add career-specific tag
    if (stepData.containsKey('careerPath')) {
      tags.add(stepData['careerPath'].toString().toLowerCase());
    }
    
    return tags;
  }

  List<String> _extractResources(Map<String, dynamic> stepData) {
    List<String> resources = [];
    
    if (stepData['resources'] is List) {
      for (final resource in stepData['resources']) {
        if (resource is Map && resource['url'] is String) {
          resources.add(resource['url']);
        }
      }
    }
    
    return resources;
  }

  /// Initialize service and listen for auth changes
  void initialize() {
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        print('🔄 RoadmapPlannerService initialized for user: ${user.uid}');
      }
    });
  }

  /// Cleanup subscriptions
  void dispose() {
    _authSubscription?.cancel();
  }
}