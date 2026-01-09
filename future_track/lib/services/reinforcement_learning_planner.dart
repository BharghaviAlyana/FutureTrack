// Reinforcement Learning-based Adaptive Planner
// Simple Q-learning approach for learning user behavior patterns
import 'dart:math' as math;
import '../models/planner_models.dart';

/// Reinforcement Learning service for adaptive task scheduling
/// 
/// This service learns from user behavior patterns to optimize future schedules:
/// - Task completion rates by time of day
/// - Preferred task durations
/// - Break patterns
/// - Difficulty preferences by energy level
class ReinforcementLearningPlanner {
  static const double _learningRate = 0.1;
  static const double _discountFactor = 0.9;
  static const double _explorationRate = 0.1;
  
  final math.Random _random = math.Random();
  
  // Q-table for state-action values
  // State: {timeOfDay, dayOfWeek, energyLevel, taskDifficulty}
  // Action: {scheduleTask, postponeTask, adjustDuration}
  final Map<String, Map<String, double>> _qTable = {};
  
  // User behavior patterns learned over time
  final UserBehaviorModel _behaviorModel = UserBehaviorModel();

  /// Learn from user task completion behavior
  /// This is called whenever a user completes, misses, or reschedules a task
  void learnFromTaskOutcome({
    required LearningTask task,
    required ScheduledTask scheduledTask,
    required TaskScheduleStatus outcome,
    int? actualDuration,
    double? difficultyRating,
    String? userFeedback,
  }) {
    print('🧠 Learning from task outcome: ${task.title} -> $outcome');
    
    // Extract state features
    var state = _extractStateFeatures(scheduledTask, task);
    var action = _getActionFromOutcome(outcome);
    
    // Calculate reward based on outcome
    var reward = _calculateReward(outcome, task, scheduledTask, actualDuration);
    
    // Update Q-value using Q-learning formula
    _updateQValue(state, action, reward);
    
    // Update behavior model with new data point
    _behaviorModel.updateBehaviorPattern(
      timeOfDay: scheduledTask.scheduledStart.hour,
      dayOfWeek: scheduledTask.scheduledStart.weekday,
      taskDuration: actualDuration ?? task.estimatedMinutes,
      wasCompleted: outcome == TaskScheduleStatus.completed,
      difficultyRating: difficultyRating,
      priority: task.priority,
    );
    
    print('✅ Learning update completed. Behavior confidence: ${_behaviorModel.getConfidenceScore().toStringAsFixed(2)}');
  }

  /// Generate intelligent schedule recommendations based on learned patterns
  Future<List<SchedulingRecommendation>> generateRecommendations({
    required List<LearningTask> tasks,
    required List<FreeTimeSlot> freeTimeSlots,
    required DateTime targetDate,
  }) async {
    print('🎯 Generating AI recommendations based on learned patterns...');
    
    List<SchedulingRecommendation> recommendations = [];
    
    for (var task in tasks) {
      if (task.status == TaskStatus.notStarted || task.status == TaskStatus.inProgress) {
        var recommendation = await _generateTaskRecommendation(
          task, freeTimeSlots, targetDate
        );
        recommendations.add(recommendation);
      }
    }
    
    // Sort by confidence score (best recommendations first)
    recommendations.sort((a, b) => b.confidence.compareTo(a.confidence));
    
    print('📊 Generated ${recommendations.length} recommendations');
    return recommendations;
  }

  /// Predict optimal task duration based on learned patterns
  int predictOptimalDuration(LearningTask task, DateTime scheduledTime) {
    var timeOfDay = scheduledTime.hour;
    var dayOfWeek = scheduledTime.weekday;
    
    // Use behavior model to predict duration
    var predictedDuration = _behaviorModel.predictTaskDuration(
      baselineDuration: task.estimatedMinutes,
      timeOfDay: timeOfDay,
      dayOfWeek: dayOfWeek,
      priority: task.priority,
    );
    
    return predictedDuration.round();
  }

  /// Predict task completion probability
  double predictCompletionProbability(LearningTask task, DateTime scheduledTime) {
    var state = _createStateKey(
      timeOfDay: scheduledTime.hour,
      dayOfWeek: scheduledTime.weekday,
      energyLevel: _getEnergyLevel(scheduledTime.hour),
      taskDifficulty: _mapPriorityToDifficulty(task.priority),
    );
    
    return _behaviorModel.getCompletionRate(
      timeOfDay: scheduledTime.hour,
      dayOfWeek: scheduledTime.weekday,
      priority: task.priority,
    );
  }

  /// Get personalized insights based on learned behavior
  List<PlannerInsight> generatePersonalizedInsights() {
    var insights = <PlannerInsight>[];
    var now = DateTime.now();
    
    // Productivity patterns insight
    var productiveHours = _behaviorModel.getMostProductiveHours();
    if (productiveHours.isNotEmpty) {
      insights.add(PlannerInsight(
        id: 'insight_productive_${now.millisecondsSinceEpoch}',
        type: PlannerInsightType.productivity,
        title: 'Peak Productivity Hours Identified',
        description: 'Your most productive hours are ${productiveHours.map((h) => "${h}:00").join(", ")}. Schedule challenging tasks during these times.',
        data: {'productiveHours': productiveHours},
        createdAt: now,
      ));
    }
    
    // Task completion patterns
    var avgCompletionRate = _behaviorModel.getAverageCompletionRate();
    if (avgCompletionRate < 0.7) {
      insights.add(PlannerInsight(
        id: 'insight_completion_${now.millisecondsSinceEpoch}',
        type: PlannerInsightType.recommendation,
        title: 'Improve Task Completion',
        description: 'Your completion rate is ${(avgCompletionRate * 100).toStringAsFixed(0)}%. Consider scheduling shorter sessions or reducing daily task load.',
        data: {'completionRate': avgCompletionRate},
        createdAt: now,
      ));
    }
    
    // Workload warning
    var dailyWorkload = _behaviorModel.getAverageDailyWorkload();
    if (dailyWorkload > 6 * 60) { // More than 6 hours
      insights.add(PlannerInsight(
        id: 'insight_workload_${now.millisecondsSinceEpoch}',
        type: PlannerInsightType.workloadWarning,
        title: 'High Workload Detected',
        description: 'Your average daily study time is ${(dailyWorkload / 60).toStringAsFixed(1)} hours. Consider spreading tasks across more days.',
        data: {'dailyWorkloadMinutes': dailyWorkload},
        createdAt: now,
      ));
    }
    
    // Achievement insights
    var streak = _behaviorModel.getCurrentStreak();
    if (streak >= 7) {
      insights.add(PlannerInsight(
        id: 'insight_achievement_${now.millisecondsSinceEpoch}',
        type: PlannerInsightType.achievement,
        title: 'Consistency Achievement!',
        description: 'Amazing! You\'ve completed tasks for $streak consecutive days. Keep up the excellent work!',
        data: {'streak': streak},
        createdAt: now,
      ));
    }
    
    return insights;
  }

  /// Private methods for Q-learning implementation
  
  String _extractStateFeatures(ScheduledTask scheduledTask, LearningTask task) {
    var timeOfDay = scheduledTask.scheduledStart.hour;
    var dayOfWeek = scheduledTask.scheduledStart.weekday;
    var energyLevel = _getEnergyLevel(timeOfDay);
    var taskDifficulty = _mapPriorityToDifficulty(task.priority);
    
    return _createStateKey(
      timeOfDay: timeOfDay,
      dayOfWeek: dayOfWeek,
      energyLevel: energyLevel,
      taskDifficulty: taskDifficulty,
    );
  }
  
  String _createStateKey({
    required int timeOfDay,
    required int dayOfWeek,
    required int energyLevel,
    required int taskDifficulty,
  }) {
    return '${timeOfDay}_${dayOfWeek}_${energyLevel}_${taskDifficulty}';
  }
  
  String _getActionFromOutcome(TaskScheduleStatus outcome) {
    switch (outcome) {
      case TaskScheduleStatus.completed:
        return 'complete';
      case TaskScheduleStatus.missed:
        return 'miss';
      case TaskScheduleStatus.rescheduled:
        return 'reschedule';
      default:
        return 'unknown';
    }
  }
  
  double _calculateReward(
    TaskScheduleStatus outcome,
    LearningTask task,
    ScheduledTask scheduledTask,
    int? actualDuration,
  ) {
    var baseReward = 0.0;
    
    switch (outcome) {
      case TaskScheduleStatus.completed:
        baseReward = 10.0;
        
        // Bonus for completing on time
        if (task.deadline != null && 
            scheduledTask.scheduledEnd.isBefore(task.deadline!)) {
          baseReward += 5.0;
        }
        
        // Bonus for completing within estimated time
        if (actualDuration != null && 
            actualDuration <= task.estimatedMinutes) {
          baseReward += 3.0;
        }
        
        // Priority bonus
        baseReward += _getPriorityBonus(task.priority);
        break;
        
      case TaskScheduleStatus.missed:
        baseReward = -10.0;
        
        // Extra penalty for missing high-priority tasks
        baseReward -= _getPriorityBonus(task.priority);
        break;
        
      case TaskScheduleStatus.rescheduled:
        baseReward = -2.0;
        break;
        
      default:
        baseReward = 0.0;
    }
    
    return baseReward;
  }
  
  void _updateQValue(String state, String action, double reward) {
    _qTable.putIfAbsent(state, () => {});
    var currentQ = _qTable[state]![action] ?? 0.0;
    
    // Q-learning update formula: Q(s,a) = Q(s,a) + α[r + γ*max(Q(s',a')) - Q(s,a)]
    var maxFutureQ = _qTable[state]?.values.isNotEmpty == true 
        ? _qTable[state]!.values.reduce(math.max)
        : 0.0;
    
    var newQ = currentQ + _learningRate * (reward + _discountFactor * maxFutureQ - currentQ);
    _qTable[state]![action] = newQ;
  }
  
  Future<SchedulingRecommendation> _generateTaskRecommendation(
    LearningTask task,
    List<FreeTimeSlot> freeTimeSlots,
    DateTime targetDate,
  ) async {
    var bestSlot = _findBestTimeSlot(task, freeTimeSlots, targetDate);
    var confidence = _calculateRecommendationConfidence(task, bestSlot);
    var reasoning = _generateReasoning(task, bestSlot);
    
    return SchedulingRecommendation(
      taskId: task.id,
      recommendedStart: bestSlot.start,
      recommendedEnd: bestSlot.end,
      confidence: confidence,
      reasoning: reasoning,
      adaptiveAdjustments: _suggestAdaptiveAdjustments(task, bestSlot),
    );
  }
  
  _TimeSlot _findBestTimeSlot(
    LearningTask task,
    List<FreeTimeSlot> freeTimeSlots,
    DateTime targetDate,
  ) {
    var bestScore = 0.0;
    _TimeSlot? bestSlot;
    
    for (var freeSlot in freeTimeSlots) {
      if (freeSlot.weekdays.contains(targetDate.weekday)) {
        var slotStart = DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          freeSlot.startTime.hour,
          freeSlot.startTime.minute,
        );
        
        var slotEnd = DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          freeSlot.endTime.hour,
          freeSlot.endTime.minute,
        );
        
        if (slotEnd.difference(slotStart).inMinutes >= task.estimatedMinutes) {
          var score = _scoreTimeSlot(task, slotStart);
          if (score > bestScore) {
            bestScore = score;
            bestSlot = _TimeSlot(start: slotStart, end: slotEnd, freeTimeSlotId: freeSlot.id);
          }
        }
      }
    }
    
    return bestSlot ?? _TimeSlot(
      start: targetDate.add(Duration(hours: 9)),
      end: targetDate.add(Duration(hours: 10)),
      freeTimeSlotId: '',
    );
  }
  
  double _scoreTimeSlot(LearningTask task, DateTime slotStart) {
    var score = 0.0;
    
    // Time of day preferences based on learned patterns
    var completionRate = _behaviorModel.getCompletionRate(
      timeOfDay: slotStart.hour,
      dayOfWeek: slotStart.weekday,
      priority: task.priority,
    );
    score += completionRate * 10;
    
    // Energy level alignment
    var energyLevel = _getEnergyLevel(slotStart.hour);
    var taskDifficulty = _mapPriorityToDifficulty(task.priority);
    if (energyLevel >= taskDifficulty) {
      score += 5.0;
    }
    
    // Deadline urgency
    if (task.deadline != null) {
      var daysUntilDeadline = task.deadline!.difference(slotStart).inDays;
      if (daysUntilDeadline < 3) {
        score += 8.0; // Urgent tasks get priority
      }
    }
    
    return score;
  }
  
  double _calculateRecommendationConfidence(LearningTask task, _TimeSlot slot) {
    var baseConfidence = 0.5;
    var behaviorConfidence = _behaviorModel.getConfidenceScore();
    var completionRate = _behaviorModel.getCompletionRate(
      timeOfDay: slot.start.hour,
      dayOfWeek: slot.start.weekday,
      priority: task.priority,
    );
    
    return (baseConfidence + behaviorConfidence + completionRate) / 3;
  }
  
  List<String> _generateReasoning(LearningTask task, _TimeSlot slot) {
    var reasons = <String>[];
    
    var completionRate = _behaviorModel.getCompletionRate(
      timeOfDay: slot.start.hour,
      dayOfWeek: slot.start.weekday,
      priority: task.priority,
    );
    
    if (completionRate > 0.8) {
      reasons.add('High success rate (${(completionRate * 100).toStringAsFixed(0)}%) at this time');
    }
    
    if (_behaviorModel.getMostProductiveHours().contains(slot.start.hour)) {
      reasons.add('Scheduled during your peak productivity hours');
    }
    
    if (task.deadline != null) {
      var daysUntilDeadline = task.deadline!.difference(slot.start).inDays;
      if (daysUntilDeadline < 7) {
        reasons.add('Prioritized due to approaching deadline');
      }
    }
    
    return reasons;
  }
  
  Map<String, dynamic> _suggestAdaptiveAdjustments(LearningTask task, _TimeSlot slot) {
    var adjustments = <String, dynamic>{};
    
    var predictedDuration = predictOptimalDuration(task, slot.start);
    if (predictedDuration != task.estimatedMinutes) {
      adjustments['suggestedDuration'] = predictedDuration;
      adjustments['durationReason'] = 'Based on your historical completion times';
    }
    
    var energyLevel = _getEnergyLevel(slot.start.hour);
    if (energyLevel < _mapPriorityToDifficulty(task.priority)) {
      adjustments['energyWarning'] = 'Consider scheduling easier tasks at this time';
    }
    
    return adjustments;
  }
  
  // Helper methods
  int _getEnergyLevel(int hour) {
    if (hour >= 6 && hour <= 10) return 3; // High energy (morning)
    if (hour >= 11 && hour <= 14) return 2; // Medium energy (midday)
    if (hour >= 15 && hour <= 18) return 2; // Medium energy (afternoon)
    if (hour >= 19 && hour <= 22) return 1; // Low energy (evening)
    return 0; // Very low energy (night/early morning)
  }
  
  int _mapPriorityToDifficulty(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.urgent: return 3;
      case TaskPriority.high: return 3;
      case TaskPriority.medium: return 2;
      case TaskPriority.low: return 1;
    }
  }
  
  double _getPriorityBonus(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.urgent: return 5.0;
      case TaskPriority.high: return 3.0;
      case TaskPriority.medium: return 1.0;
      case TaskPriority.low: return 0.0;
    }
  }
}

/// Model to track and predict user behavior patterns
class UserBehaviorModel {
  final Map<String, List<TaskCompletion>> _taskHistory = {};
  final Map<int, double> _productivityByHour = {};
  final Map<int, double> _productivityByDay = {};
  int _totalTasks = 0;
  int _completedTasks = 0;
  int _currentStreak = 0;
  DateTime? _lastTaskDate;

  void updateBehaviorPattern({
    required int timeOfDay,
    required int dayOfWeek,
    required int taskDuration,
    required bool wasCompleted,
    double? difficultyRating,
    TaskPriority? priority,
  }) {
    var key = '${timeOfDay}_${dayOfWeek}';
    _taskHistory.putIfAbsent(key, () => []).add(
      TaskCompletion(
        timeOfDay: timeOfDay,
        dayOfWeek: dayOfWeek,
        duration: taskDuration,
        wasCompleted: wasCompleted,
        difficultyRating: difficultyRating,
        priority: priority,
        timestamp: DateTime.now(),
      ),
    );
    
    _totalTasks++;
    if (wasCompleted) {
      _completedTasks++;
      _updateStreak();
    } else {
      _currentStreak = 0;
    }
    
    _updateProductivityMaps(timeOfDay, dayOfWeek, wasCompleted);
  }
  
  double getCompletionRate({
    required int timeOfDay,
    required int dayOfWeek,
    TaskPriority? priority,
  }) {
    var key = '${timeOfDay}_${dayOfWeek}';
    var history = _taskHistory[key] ?? [];
    
    if (history.isEmpty) return 0.5; // Default neutral rate
    
    var relevantTasks = priority != null 
        ? history.where((h) => h.priority == priority).toList()
        : history;
    
    if (relevantTasks.isEmpty) return 0.5;
    
    var completed = relevantTasks.where((h) => h.wasCompleted).length;
    return completed / relevantTasks.length;
  }
  
  int predictTaskDuration({
    required int baselineDuration,
    required int timeOfDay,
    required int dayOfWeek,
    TaskPriority? priority,
  }) {
    var key = '${timeOfDay}_${dayOfWeek}';
    var history = _taskHistory[key] ?? [];
    
    if (history.isEmpty) return baselineDuration;
    
    var relevantTasks = priority != null 
        ? history.where((h) => h.priority == priority).toList()
        : history;
    
    if (relevantTasks.isEmpty) return baselineDuration;
    
    var avgDuration = relevantTasks
        .map((h) => h.duration)
        .reduce((a, b) => a + b) / relevantTasks.length;
    
    // Blend historical average with baseline
    return ((avgDuration * 0.7) + (baselineDuration * 0.3)).round();
  }
  
  List<int> getMostProductiveHours() {
    if (_productivityByHour.isEmpty) return [];
    
    var sortedHours = _productivityByHour.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return sortedHours.take(3).map((e) => e.key).toList();
  }
  
  double getAverageCompletionRate() {
    return _totalTasks > 0 ? _completedTasks / _totalTasks : 0.0;
  }
  
  double getAverageDailyWorkload() {
    if (_taskHistory.isEmpty) return 0.0;
    
    var dailyWorkloads = <DateTime, int>{};
    
    for (var entries in _taskHistory.values) {
      for (var task in entries) {
        var date = DateTime(
          task.timestamp.year,
          task.timestamp.month,
          task.timestamp.day,
        );
        dailyWorkloads[date] = (dailyWorkloads[date] ?? 0) + task.duration;
      }
    }
    
    return dailyWorkloads.isNotEmpty 
        ? dailyWorkloads.values.reduce((a, b) => a + b) / dailyWorkloads.length
        : 0.0;
  }
  
  int getCurrentStreak() => _currentStreak;
  
  double getConfidenceScore() {
    // Confidence increases with more data points
    var dataPoints = _taskHistory.values.fold(0, (sum, list) => sum + list.length);
    return math.min(1.0, dataPoints / 50); // Full confidence after 50 data points
  }
  
  void _updateProductivityMaps(int timeOfDay, int dayOfWeek, bool wasCompleted) {
    var currentHourScore = _productivityByHour[timeOfDay] ?? 0.5;
    var currentDayScore = _productivityByDay[dayOfWeek] ?? 0.5;
    
    var outcome = wasCompleted ? 1.0 : 0.0;
    var alpha = 0.1; // Learning rate
    
    _productivityByHour[timeOfDay] = currentHourScore + alpha * (outcome - currentHourScore);
    _productivityByDay[dayOfWeek] = currentDayScore + alpha * (outcome - currentDayScore);
  }
  
  void _updateStreak() {
    var today = DateTime.now();
    var todayDate = DateTime(today.year, today.month, today.day);
    
    if (_lastTaskDate == null) {
      _currentStreak = 1;
    } else {
      var lastDate = DateTime(_lastTaskDate!.year, _lastTaskDate!.month, _lastTaskDate!.day);
      var daysDiff = todayDate.difference(lastDate).inDays;
      
      if (daysDiff == 1) {
        _currentStreak++;
      } else if (daysDiff > 1) {
        _currentStreak = 1;
      }
      // If same day, streak stays the same
    }
    
    _lastTaskDate = today;
  }
}

/// Task completion record for behavior analysis
class TaskCompletion {
  final int timeOfDay;
  final int dayOfWeek;
  final int duration;
  final bool wasCompleted;
  final double? difficultyRating;
  final TaskPriority? priority;
  final DateTime timestamp;

  TaskCompletion({
    required this.timeOfDay,
    required this.dayOfWeek,
    required this.duration,
    required this.wasCompleted,
    this.difficultyRating,
    this.priority,
    required this.timestamp,
  });
}

/// AI-generated scheduling recommendation
class SchedulingRecommendation {
  final String taskId;
  final DateTime recommendedStart;
  final DateTime recommendedEnd;
  final double confidence; // 0.0 to 1.0
  final List<String> reasoning;
  final Map<String, dynamic> adaptiveAdjustments;

  SchedulingRecommendation({
    required this.taskId,
    required this.recommendedStart,
    required this.recommendedEnd,
    required this.confidence,
    required this.reasoning,
    this.adaptiveAdjustments = const {},
  });
}

/// Internal time slot class for recommendations
class _TimeSlot {
  final DateTime start;
  final DateTime end;
  final String freeTimeSlotId;

  _TimeSlot({
    required this.start,
    required this.end,
    required this.freeTimeSlotId,
  });

  int get durationMinutes => end.difference(start).inMinutes;
}