// Models for Planner functionality
import 'package:flutter/material.dart';

/// Represents a learning task in the planner
class LearningTask {
  final String id;
  final String title;
  final String description;
  final TaskPriority priority;
  final int estimatedMinutes; // Renamed for consistency with service
  final DateTime? deadline;
  final TaskStatus status;
  final TaskCategory category;
  final String? careerPath;
  final List<String> tags;
  final List<String> subtasks;
  final List<String> resources;
  final DateTime createdAt;
  final DateTime? scheduledAt;
  final DateTime? completedAt;
  final int? actualDurationMinutes;
  final double? difficultyRating; // 1-5 scale
  final String? notes;
  final Map<String, dynamic>? metadata; // For roadmap integration

  LearningTask({
    required this.id,
    required this.title,
    required this.description,
    required this.priority,
    int? estimatedMinutes,
    int? estimatedDurationMinutes, // Backward compatibility
    DateTime? deadline,
    DateTime? dueDate, // Backward compatibility
    this.status = TaskStatus.notStarted,
    this.category = TaskCategory.learning,
    this.careerPath,
    this.tags = const [],
    this.subtasks = const [],
    this.resources = const [],
    required this.createdAt,
    this.scheduledAt,
    this.completedAt,
    this.actualDurationMinutes,
    this.difficultyRating,
    this.notes,
    this.metadata,
  }) : estimatedMinutes = estimatedMinutes ?? estimatedDurationMinutes ?? 0,
       deadline = deadline ?? dueDate;

  // Computed properties for roadmap integration
  bool get isRoadmapTask => metadata?['isRoadmapTask'] == true;
  String? get roadmapId => metadata?['roadmapId'] as String?;
  
  // Backward compatibility getters
  int get estimatedDurationMinutes => estimatedMinutes;
  DateTime? get dueDate => deadline;
  int? get roadmapStepIndex => metadata?['stepIndex'] as int?;
  Map<String, dynamic>? get roadmapProjectData => metadata?['project'] as Map<String, dynamic>?;

  LearningTask copyWith({
    String? id,
    String? title,
    String? description,
    TaskPriority? priority,
    int? estimatedMinutes,
    DateTime? deadline,
    TaskStatus? status,
    TaskCategory? category,
    String? careerPath,
    List<String>? tags,
    List<String>? subtasks,
    List<String>? resources,
    DateTime? createdAt,
    DateTime? scheduledAt,
    DateTime? completedAt,
    int? actualDurationMinutes,
    double? difficultyRating,
    String? notes,
    Map<String, dynamic>? metadata,
  }) {
    return LearningTask(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      deadline: deadline ?? this.deadline,
      status: status ?? this.status,
      category: category ?? this.category,
      careerPath: careerPath ?? this.careerPath,
      tags: tags ?? this.tags,
      subtasks: subtasks ?? this.subtasks,
      resources: resources ?? this.resources,
      createdAt: createdAt ?? this.createdAt,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      completedAt: completedAt ?? this.completedAt,
      actualDurationMinutes: actualDurationMinutes ?? this.actualDurationMinutes,
      difficultyRating: difficultyRating ?? this.difficultyRating,
      notes: notes ?? this.notes,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'priority': priority.index,
      'estimatedMinutes': estimatedMinutes,
      'deadline': deadline?.millisecondsSinceEpoch,
      'status': status.index,
      'category': category.index,
      'careerPath': careerPath,
      'tags': tags,
      'subtasks': subtasks,
      'resources': resources,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'scheduledAt': scheduledAt?.millisecondsSinceEpoch,
      'completedAt': completedAt?.millisecondsSinceEpoch,
      'actualDurationMinutes': actualDurationMinutes,
      'difficultyRating': difficultyRating,
      'notes': notes,
      'metadata': metadata,
    };
  }

  static LearningTask fromJson(Map<String, dynamic> json) {
    return LearningTask(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      priority: TaskPriority.values[json['priority']],
      estimatedMinutes: json['estimatedMinutes'] ?? json['estimatedDurationMinutes'], // Backward compatibility
      deadline: json['deadline'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(json['deadline'])
          : null,
      status: TaskStatus.values[json['status']],
      category: json['category'] != null ? TaskCategory.values[json['category']] : TaskCategory.learning,
      careerPath: json['careerPath'],
      tags: List<String>.from(json['tags'] ?? []),
      subtasks: List<String>.from(json['subtasks'] ?? []),
      resources: List<String>.from(json['resources'] ?? []),
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt']),
      scheduledAt: json['scheduledAt'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(json['scheduledAt'])
          : null,
      completedAt: json['completedAt'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(json['completedAt'])
          : null,
      actualDurationMinutes: json['actualDurationMinutes'],
      difficultyRating: json['difficultyRating']?.toDouble(),
      notes: json['notes'],
      metadata: json['metadata'] != null ? Map<String, dynamic>.from(json['metadata']) : null,
    );
  }
}

/// Task categories
enum TaskCategory {
  learning,
  project,
  assignment,
  review,
  practice,
  reading,
  video,
  research,
  exam
}

/// Task priority levels
enum TaskPriority {
  low,
  medium,
  high,
  urgent
}

/// Task status
enum TaskStatus {
  notStarted,
  inProgress,
  completed,
  cancelled,
  onHold,
  pending,
  missed,
  rescheduled
}

/// User's daily free time slots
class FreeTimeSlot {
  final String id;
  final String title;
  final String description;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final List<int> weekdays; // 1-7, Monday to Sunday
  final DateTime createdAt;
  final bool isActive;

  FreeTimeSlot({
    required this.id,
    required this.title,
    this.description = '',
    required this.startTime,
    required this.endTime,
    required this.weekdays,
    required this.createdAt,
    this.isActive = true,
  });

  Duration get duration {
    final start = Duration(hours: startTime.hour, minutes: startTime.minute);
    final end = Duration(hours: endTime.hour, minutes: endTime.minute);
    return end - start;
  }

  int get durationMinutes => duration.inMinutes;

  FreeTimeSlot copyWith({
    String? id,
    String? title,
    String? description,
    TimeOfDay? startTime,
    TimeOfDay? endTime,
    List<int>? weekdays,
    DateTime? createdAt,
    bool? isActive,
  }) {
    return FreeTimeSlot(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      weekdays: weekdays ?? this.weekdays,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'startTime': {'hour': startTime.hour, 'minute': startTime.minute},
      'endTime': {'hour': endTime.hour, 'minute': endTime.minute},
      'weekdays': weekdays,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'isActive': isActive,
    };
  }

  static FreeTimeSlot fromJson(Map<String, dynamic> json) {
    return FreeTimeSlot(
      id: json['id'],
      title: json['title'] ?? 'Free Time',
      description: json['description'] ?? '',
      startTime: TimeOfDay(
        hour: json['startTime']['hour'],
        minute: json['startTime']['minute'],
      ),
      endTime: TimeOfDay(
        hour: json['endTime']['hour'],
        minute: json['endTime']['minute'],
      ),
      weekdays: List<int>.from(json['weekdays']),
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt']),
      isActive: json['isActive'] ?? true,
    );
  }
}

/// Scheduled task with specific time allocation
class ScheduledTask {
  final String id;
  final String taskId;
  final DateTime scheduledStart;
  final DateTime scheduledEnd;
  final TaskScheduleStatus status;
  final String? freeTimeSlotId;
  final DateTime createdAt;
  final double? confidenceScore; // AI confidence in this scheduling

  ScheduledTask({
    required this.id,
    required this.taskId,
    required this.scheduledStart,
    required this.scheduledEnd,
    this.status = TaskScheduleStatus.scheduled,
    this.freeTimeSlotId,
    required this.createdAt,
    this.confidenceScore,
  });

  Duration get duration => scheduledEnd.difference(scheduledStart);
  int get durationMinutes => duration.inMinutes;

  ScheduledTask copyWith({
    String? id,
    String? taskId,
    DateTime? scheduledStart,
    DateTime? scheduledEnd,
    TaskScheduleStatus? status,
    String? freeTimeSlotId,
    DateTime? createdAt,
    double? confidenceScore,
  }) {
    return ScheduledTask(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      scheduledStart: scheduledStart ?? this.scheduledStart,
      scheduledEnd: scheduledEnd ?? this.scheduledEnd,
      status: status ?? this.status,
      freeTimeSlotId: freeTimeSlotId ?? this.freeTimeSlotId,
      createdAt: createdAt ?? this.createdAt,
      confidenceScore: confidenceScore ?? this.confidenceScore,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'taskId': taskId,
      'scheduledStart': scheduledStart.millisecondsSinceEpoch,
      'scheduledEnd': scheduledEnd.millisecondsSinceEpoch,
      'status': status.index,
      'freeTimeSlotId': freeTimeSlotId,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'confidenceScore': confidenceScore,
    };
  }

  static ScheduledTask fromJson(Map<String, dynamic> json) {
    return ScheduledTask(
      id: json['id'],
      taskId: json['taskId'],
      scheduledStart: DateTime.fromMillisecondsSinceEpoch(json['scheduledStart']),
      scheduledEnd: DateTime.fromMillisecondsSinceEpoch(json['scheduledEnd']),
      status: TaskScheduleStatus.values[json['status']],
      freeTimeSlotId: json['freeTimeSlotId'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt']),
      confidenceScore: json['confidenceScore']?.toDouble(),
    );
  }
}

/// Status of scheduled tasks
enum TaskScheduleStatus {
  scheduled,
  started,
  completed,
  missed,
  cancelled,
  rescheduled
}

/// AI Planner insights and analytics
class PlannerInsight {
  final String id;
  final PlannerInsightType type;
  final String title;
  final String description;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final bool isRead;

  PlannerInsight({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.data,
    required this.createdAt,
    this.isRead = false,
  });

  PlannerInsight copyWith({
    String? id,
    PlannerInsightType? type,
    String? title,
    String? description,
    Map<String, dynamic>? data,
    DateTime? createdAt,
    bool? isRead,
  }) {
    return PlannerInsight(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      description: description ?? this.description,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.index,
      'title': title,
      'description': description,
      'data': data,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'isRead': isRead,
    };
  }

  static PlannerInsight fromJson(Map<String, dynamic> json) {
    return PlannerInsight(
      id: json['id'],
      type: PlannerInsightType.values[json['type']],
      title: json['title'],
      description: json['description'],
      data: Map<String, dynamic>.from(json['data']),
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt']),
      isRead: json['isRead'] ?? false,
    );
  }
}

/// Types of AI insights
enum PlannerInsightType {
  productivity,
  timeOptimization,
  habitPattern,
  workloadWarning,
  recommendation,
  achievement,
  timeManagement,
  learning
}

/// Notification model
class PlannerNotification {
  final String id;
  final NotificationType type;
  final String title;
  final String message;
  final Map<String, dynamic>? data;
  final DateTime scheduledTime;
  final DateTime? sentAt;
  final bool isRead;
  final NotificationPriority priority;

  PlannerNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    this.data,
    required this.scheduledTime,
    this.sentAt,
    this.isRead = false,
    this.priority = NotificationPriority.normal,
  });

  PlannerNotification copyWith({
    String? id,
    NotificationType? type,
    String? title,
    String? message,
    Map<String, dynamic>? data,
    DateTime? scheduledTime,
    DateTime? sentAt,
    bool? isRead,
    NotificationPriority? priority,
  }) {
    return PlannerNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      data: data ?? this.data,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      sentAt: sentAt ?? this.sentAt,
      isRead: isRead ?? this.isRead,
      priority: priority ?? this.priority,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.index,
      'title': title,
      'message': message,
      'data': data,
      'scheduledTime': scheduledTime.millisecondsSinceEpoch,
      'sentAt': sentAt?.millisecondsSinceEpoch,
      'isRead': isRead,
      'priority': priority.index,
    };
  }

  static PlannerNotification fromJson(Map<String, dynamic> json) {
    return PlannerNotification(
      id: json['id'],
      type: NotificationType.values[json['type']],
      title: json['title'],
      message: json['message'],
      data: json['data'] != null ? Map<String, dynamic>.from(json['data']) : null,
      scheduledTime: DateTime.fromMillisecondsSinceEpoch(json['scheduledTime']),
      sentAt: json['sentAt'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(json['sentAt'])
          : null,
      isRead: json['isRead'] ?? false,
      priority: NotificationPriority.values[json['priority'] ?? 1],
    );
  }
}

/// Types of notifications
enum NotificationType {
  taskReminder,
  missedTask,
  rescheduledTask,
  freeTimePrompt,
  achievement,
  insight,
  deadline
}

/// Notification priority levels
enum NotificationPriority {
  low,
  normal,
  high,
  urgent
}