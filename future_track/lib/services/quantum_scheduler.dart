// Quantum Annealing-inspired Task Scheduling Service
// Classical approximation of quantum annealing for optimization
import 'dart:math' as math;
import '../models/planner_models.dart';

/// Classical simulation of Quantum Annealing for task scheduling optimization
/// 
/// This service uses simulated annealing (classical approximation) to optimize
/// task scheduling by minimizing energy states representing conflicts, missed
/// deadlines, and user stress.
class QuantumInspiredScheduler {
  static const double _initialTemperature = 1000.0;
  static const double _coolingRate = 0.95;
  static const double _minTemperature = 0.01;
  static const int _maxIterations = 1000;
  
  final math.Random _random = math.Random();

  /// Optimizes task schedule using quantum-inspired annealing
  /// 
  /// Energy function minimizes:
  /// - Task conflicts (overlap penalty)
  /// - Deadline violations (urgency penalty)
  /// - User stress (workload distribution penalty)
  /// - Free time gaps (efficiency penalty)
  Future<List<ScheduledTask>> optimizeSchedule({
    required List<LearningTask> tasks,
    required List<FreeTimeSlot> freeTimeSlots,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    print('🔮 Starting Quantum-Inspired Schedule Optimization...');
    
    // Initialize random schedule as starting state
    List<ScheduledTask> currentSchedule = _generateInitialSchedule(
      tasks, freeTimeSlots, startDate, endDate
    );
    
    double currentEnergy = _calculateEnergyState(currentSchedule, tasks);
    List<ScheduledTask> bestSchedule = List.from(currentSchedule);
    double bestEnergy = currentEnergy;
    
    double temperature = _initialTemperature;
    int iteration = 0;
    
    // Quantum-inspired annealing process
    while (temperature > _minTemperature && iteration < _maxIterations) {
      // Generate neighbor state (small modification to current schedule)
      List<ScheduledTask> neighborSchedule = _generateNeighborState(
        currentSchedule, freeTimeSlots
      );
      
      double neighborEnergy = _calculateEnergyState(neighborSchedule, tasks);
      double energyDelta = neighborEnergy - currentEnergy;
      
      // Quantum-inspired acceptance probability
      // Mimics quantum tunneling through energy barriers
      bool accept = false;
      if (energyDelta < 0) {
        // Better solution, always accept
        accept = true;
      } else {
        // Worse solution, accept with probability based on temperature
        // This allows escaping local minima (quantum tunneling effect)
        double acceptanceProbability = math.exp(-energyDelta / temperature);
        accept = _random.nextDouble() < acceptanceProbability;
      }
      
      if (accept) {
        currentSchedule = neighborSchedule;
        currentEnergy = neighborEnergy;
        
        // Track best solution found
        if (neighborEnergy < bestEnergy) {
          bestSchedule = List.from(neighborSchedule);
          bestEnergy = neighborEnergy;
          print('✨ Found better schedule with energy: ${bestEnergy.toStringAsFixed(2)}');
        }
      }
      
      // Cool down temperature (annealing process)
      temperature *= _coolingRate;
      iteration++;
      
      // Progress logging every 100 iterations
      if (iteration % 100 == 0) {
        print('🌀 Iteration $iteration: Energy=${currentEnergy.toStringAsFixed(2)}, Temp=${temperature.toStringAsFixed(3)}');
      }
    }
    
    print('🎯 Optimization completed. Final energy: ${bestEnergy.toStringAsFixed(2)}');
    print('📊 Schedule quality: ${_getQualityRating(bestEnergy)}');
    
    return bestSchedule;
  }

  /// Calculate energy state of the schedule
  /// Lower energy = better schedule
  double _calculateEnergyState(List<ScheduledTask> schedule, List<LearningTask> tasks) {
    double energy = 0.0;
    
    // 1. Conflict penalty (overlapping tasks)
    energy += _calculateConflictPenalty(schedule) * 100;
    
    // 2. Deadline violation penalty
    energy += _calculateDeadlinePenalty(schedule, tasks) * 200;
    
    // 3. Workload distribution penalty (stress factor)
    energy += _calculateWorkloadPenalty(schedule) * 50;
    
    // 4. Free time efficiency penalty
    energy += _calculateEfficiencyPenalty(schedule) * 25;
    
    // 5. Priority violation penalty
    energy += _calculatePriorityPenalty(schedule, tasks) * 75;
    
    return energy;
  }

  /// Calculate penalty for overlapping tasks
  double _calculateConflictPenalty(List<ScheduledTask> schedule) {
    double penalty = 0.0;
    
    for (int i = 0; i < schedule.length; i++) {
      for (int j = i + 1; j < schedule.length; j++) {
        if (_tasksOverlap(schedule[i], schedule[j])) {
          penalty += 1.0;
        }
      }
    }
    
    return penalty;
  }

  /// Calculate penalty for missed deadlines
  double _calculateDeadlinePenalty(List<ScheduledTask> schedule, List<LearningTask> tasks) {
    double penalty = 0.0;
    
    for (var scheduledTask in schedule) {
      var task = tasks.firstWhere((t) => t.id == scheduledTask.taskId);
      if (task.deadline != null && 
          scheduledTask.scheduledEnd.isAfter(task.deadline!)) {
        // Penalty increases exponentially with delay
        var delay = scheduledTask.scheduledEnd.difference(task.deadline!).inHours;
        penalty += math.pow(delay / 24, 2); // Quadratic penalty
      }
    }
    
    return penalty;
  }

  /// Calculate penalty for uneven workload distribution
  double _calculateWorkloadPenalty(List<ScheduledTask> schedule) {
    if (schedule.isEmpty) return 0.0;
    
    // Group tasks by day
    Map<DateTime, List<ScheduledTask>> dailyTasks = {};
    for (var task in schedule) {
      var day = DateTime(task.scheduledStart.year, task.scheduledStart.month, task.scheduledStart.day);
      dailyTasks.putIfAbsent(day, () => []).add(task);
    }
    
    // Calculate daily workloads
    List<double> dailyWorkloads = dailyTasks.values.map((tasks) => 
      tasks.fold(0.0, (sum, task) => sum + task.durationMinutes.toDouble())
    ).toList();
    
    if (dailyWorkloads.isEmpty) return 0.0;
    
    // Calculate variance (lower variance = better distribution)
    double mean = dailyWorkloads.reduce((a, b) => a + b) / dailyWorkloads.length;
    double variance = dailyWorkloads.fold(0.0, (sum, workload) => 
      sum + math.pow(workload - mean, 2)
    ) / dailyWorkloads.length;
    
    return math.sqrt(variance) / 60; // Normalize by hour
  }

  /// Calculate penalty for inefficient time usage
  double _calculateEfficiencyPenalty(List<ScheduledTask> schedule) {
    double penalty = 0.0;
    
    // Sort by start time
    var sortedTasks = List.from(schedule)
      ..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));
    
    // Penalty for large gaps between tasks (same day)
    for (int i = 0; i < sortedTasks.length - 1; i++) {
      var current = sortedTasks[i];
      var next = sortedTasks[i + 1];
      
      // If same day
      if (_sameDay(current.scheduledEnd, next.scheduledStart)) {
        var gap = next.scheduledStart.difference(current.scheduledEnd).inMinutes;
        if (gap > 30) { // Penalty for gaps > 30 minutes
          penalty += (gap - 30) / 60; // Hours of wasted time
        }
      }
    }
    
    return penalty;
  }

  /// Calculate penalty for priority violations
  double _calculatePriorityPenalty(List<ScheduledTask> schedule, List<LearningTask> tasks) {
    double penalty = 0.0;
    
    var taskMap = Map.fromIterable(tasks, key: (t) => t.id, value: (t) => t);
    
    for (var scheduledTask in schedule) {
      var task = taskMap[scheduledTask.taskId];
      if (task != null) {
        // Higher priority tasks should be scheduled sooner
        var dayFromNow = scheduledTask.scheduledStart.difference(DateTime.now()).inDays;
        var priorityMultiplier = _getPriorityMultiplier(task.priority);
        
        penalty += dayFromNow * priorityMultiplier;
      }
    }
    
    return penalty;
  }

  /// Generate initial random schedule
  List<ScheduledTask> _generateInitialSchedule(
    List<LearningTask> tasks,
    List<FreeTimeSlot> freeTimeSlots,
    DateTime startDate,
    DateTime endDate,
  ) {
    List<ScheduledTask> schedule = [];
    var availableSlots = _generateAvailableTimeSlots(freeTimeSlots, startDate, endDate);
    
    for (var task in tasks) {
      if (task.status != TaskStatus.completed && availableSlots.isNotEmpty) {
        // Find suitable time slot
        var slotIndex = _random.nextInt(availableSlots.length);
        var slot = availableSlots[slotIndex];
        
        if (slot.durationMinutes >= task.estimatedMinutes) {
          var scheduledTask = ScheduledTask(
            id: 'sched_${task.id}_${DateTime.now().millisecondsSinceEpoch}',
            taskId: task.id,
            scheduledStart: slot.start,
            scheduledEnd: slot.start.add(Duration(minutes: task.estimatedMinutes)),
            createdAt: DateTime.now(),
          );
          
          schedule.add(scheduledTask);
          
          // Remove or split the used time slot
          availableSlots.removeAt(slotIndex);
          
          // Add remaining time if slot was larger than needed
          var remainingTime = slot.durationMinutes - task.estimatedMinutes;
          if (remainingTime > 15) { // Only if remaining time > 15 minutes
            availableSlots.add(_TimeSlot(
              start: scheduledTask.scheduledEnd,
              end: slot.end,
              freeTimeSlotId: slot.freeTimeSlotId,
            ));
          }
        }
      }
    }
    
    return schedule;
  }

  /// Generate neighbor state for annealing
  List<ScheduledTask> _generateNeighborState(
    List<ScheduledTask> currentSchedule,
    List<FreeTimeSlot> freeTimeSlots,
  ) {
    if (currentSchedule.isEmpty) return currentSchedule;
    
    var newSchedule = List<ScheduledTask>.from(currentSchedule);
    
    // Random modification strategies
    var strategy = _random.nextInt(3);
    
    switch (strategy) {
      case 0: // Swap two tasks
        if (newSchedule.length >= 2) {
          var i = _random.nextInt(newSchedule.length);
          var j = _random.nextInt(newSchedule.length);
          if (i != j) {
            var temp = newSchedule[i];
            newSchedule[i] = newSchedule[j].copyWith(
              scheduledStart: temp.scheduledStart,
              scheduledEnd: temp.scheduledEnd,
            );
            newSchedule[j] = temp.copyWith(
              scheduledStart: newSchedule[j].scheduledStart,
              scheduledEnd: newSchedule[j].scheduledEnd,
            );
          }
        }
        break;
        
      case 1: // Shift task to different time
        var taskIndex = _random.nextInt(newSchedule.length);
        var task = newSchedule[taskIndex];
        var timeShift = (_random.nextInt(240) - 120); // ±2 hours in minutes
        newSchedule[taskIndex] = task.copyWith(
          scheduledStart: task.scheduledStart.add(Duration(minutes: timeShift)),
          scheduledEnd: task.scheduledEnd.add(Duration(minutes: timeShift)),
        );
        break;
        
      case 2: // Adjust task duration slightly
        var taskIndex = _random.nextInt(newSchedule.length);
        var task = newSchedule[taskIndex];
        var durationChange = (_random.nextInt(30) - 15); // ±15 minutes
        var newDuration = math.max(15, task.durationMinutes + durationChange);
        newSchedule[taskIndex] = task.copyWith(
          scheduledEnd: task.scheduledStart.add(Duration(minutes: newDuration)),
        );
        break;
    }
    
    return newSchedule;
  }

  /// Helper methods
  bool _tasksOverlap(ScheduledTask task1, ScheduledTask task2) {
    return task1.scheduledStart.isBefore(task2.scheduledEnd) &&
           task2.scheduledStart.isBefore(task1.scheduledEnd);
  }
  
  bool _sameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
           date1.month == date2.month &&
           date1.day == date2.day;
  }
  
  double _getPriorityMultiplier(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.urgent: return 0.1;
      case TaskPriority.high: return 0.3;
      case TaskPriority.medium: return 0.6;
      case TaskPriority.low: return 1.0;
    }
  }
  
  String _getQualityRating(double energy) {
    if (energy < 50) return 'Excellent';
    if (energy < 100) return 'Good';
    if (energy < 200) return 'Fair';
    return 'Needs Improvement';
  }

  /// Generate available time slots from user's free time
  List<_TimeSlot> _generateAvailableTimeSlots(
    List<FreeTimeSlot> freeTimeSlots,
    DateTime startDate,
    DateTime endDate,
  ) {
    List<_TimeSlot> slots = [];
    
    for (var freeSlot in freeTimeSlots.where((slot) => slot.isActive)) {
      var currentDate = startDate;
      
      while (currentDate.isBefore(endDate) || currentDate.isAtSameMomentAs(endDate)) {
        if (freeSlot.weekdays.contains(currentDate.weekday)) {
          var slotStart = DateTime(
            currentDate.year,
            currentDate.month,
            currentDate.day,
            freeSlot.startTime.hour,
            freeSlot.startTime.minute,
          );
          
          var slotEnd = DateTime(
            currentDate.year,
            currentDate.month,
            currentDate.day,
            freeSlot.endTime.hour,
            freeSlot.endTime.minute,
          );
          
          if (slotStart.isAfter(DateTime.now())) {
            slots.add(_TimeSlot(
              start: slotStart,
              end: slotEnd,
              freeTimeSlotId: freeSlot.id,
            ));
          }
        }
        
        currentDate = currentDate.add(Duration(days: 1));
      }
    }
    
    return slots;
  }
}

/// Internal time slot representation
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