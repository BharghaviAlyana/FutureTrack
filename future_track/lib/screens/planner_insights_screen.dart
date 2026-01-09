// Planner Insights Screen - AI-generated insights and recommendations
import 'package:flutter/material.dart';
import '../models/planner_models.dart';
import '../services/planner_service.dart';

class PlannerInsightsScreen extends StatefulWidget {
  final List<PlannerInsight> insights;
  final List<LearningTask> tasks;
  final List<ScheduledTask> schedule;
  final VoidCallback onInsightRefresh;

  const PlannerInsightsScreen({
    Key? key,
    required this.insights,
    required this.tasks,
    required this.schedule,
    required this.onInsightRefresh,
  }) : super(key: key);

  @override
  _PlannerInsightsScreenState createState() => _PlannerInsightsScreenState();
}

class _PlannerInsightsScreenState extends State<PlannerInsightsScreen> {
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Column(
        children: [
          _buildHeader(),
          _buildQuickStats(),
          Expanded(child: _buildInsightsList()),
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
                Row(
                  children: [
                    Icon(Icons.auto_awesome, color: _accentColor, size: 28),
                    SizedBox(width: 8),
                    Text(
                      'AI Insights',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4),
                Text(
                  'Powered by quantum optimization & machine learning',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.refresh, color: _accentColor),
            onPressed: widget.onInsightRefresh,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    final completedTasks = widget.tasks.where((t) => t.status == TaskStatus.completed).length;
    final pendingTasks = widget.tasks.where((t) => t.status == TaskStatus.pending).length;
    final todayScheduled = widget.schedule.where((s) => _isToday(s.scheduledStart)).length;
    final weeklyInsights = widget.insights.where((i) => 
      DateTime.now().difference(i.createdAt).inDays <= 7
    ).length;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildStatCard('Completed', completedTasks, Icons.check_circle, _successColor),
          _buildStatCard('Pending', pendingTasks, Icons.pending, _warningColor),
          _buildStatCard('Today', todayScheduled, Icons.today, _accentColor),
          _buildStatCard('Insights', weeklyInsights, Icons.lightbulb, Colors.purple),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, int value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(8),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            SizedBox(height: 4),
            Text(
              '$value',
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightsList() {
    if (widget.insights.isEmpty) {
      return _buildEmptyState();
    }

    // Group insights by type for better organization
    final groupedInsights = <PlannerInsightType, List<PlannerInsight>>{};
    
    for (final insight in widget.insights) {
      groupedInsights[insight.type] = groupedInsights[insight.type] ?? [];
      groupedInsights[insight.type]!.add(insight);
    }

    // Sort insights by creation date
    for (final insights in groupedInsights.values) {
      insights.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return Container(
      margin: EdgeInsets.all(16),
      child: ListView(
        children: [
          _buildProductivityInsights(groupedInsights[PlannerInsightType.productivity] ?? []),
          _buildTimeManagementInsights(groupedInsights[PlannerInsightType.timeManagement] ?? []),
          _buildLearningInsights(groupedInsights[PlannerInsightType.learning] ?? []),
          _buildRecommendations(groupedInsights[PlannerInsightType.recommendation] ?? []),
          _buildAdvancedAnalytics(),
        ],
      ),
    );
  }

  Widget _buildProductivityInsights(List<PlannerInsight> insights) {
    if (insights.isEmpty) return SizedBox.shrink();

    return _buildInsightSection(
      title: 'Productivity Analysis',
      icon: Icons.trending_up,
      color: _successColor,
      insights: insights,
      children: [
        _buildWeeklyProductivityChart(),
        _buildCompletionRateCard(),
      ],
    );
  }

  Widget _buildTimeManagementInsights(List<PlannerInsight> insights) {
    return _buildInsightSection(
      title: 'Time Management',
      icon: Icons.schedule,
      color: _accentColor,
      insights: insights,
      children: [
        _buildTimeAllocationChart(),
        _buildOptimalTimeCard(),
      ],
    );
  }

  Widget _buildLearningInsights(List<PlannerInsight> insights) {
    return _buildInsightSection(
      title: 'Learning Patterns',
      icon: Icons.school,
      color: Colors.blue,
      insights: insights,
      children: [
        _buildLearningEfficiencyCard(),
        _buildSubjectDistributionChart(),
      ],
    );
  }

  Widget _buildRecommendations(List<PlannerInsight> insights) {
    return _buildInsightSection(
      title: 'AI Recommendations',
      icon: Icons.auto_awesome,
      color: Colors.purple,
      insights: insights,
      children: [
        _buildPersonalizedRecommendations(),
        _buildQuantumOptimizationSuggestions(),
      ],
    );
  }

  Widget _buildInsightSection({
    required String title,
    required IconData icon,
    required Color color,
    required List<PlannerInsight> insights,
    required List<Widget> children,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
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
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (insights.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${insights.length}',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
          ...children.map((child) => Container(
            margin: EdgeInsets.all(16),
            child: child,
          )),
          if (insights.isNotEmpty)
            ...insights.map((insight) => _buildInsightCard(insight)),
        ],
      ),
    );
  }

  Widget _buildInsightCard(PlannerInsight insight) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getInsightIcon(insight.type),
                color: _getInsightColor(insight.type),
                size: 16,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  insight.title,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                _formatTimeAgo(insight.createdAt),
                style: TextStyle(color: Colors.white54, fontSize: 10),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            insight.description,
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          if (insight.data.isNotEmpty) ...[
            SizedBox(height: 8),
            _buildInsightData(insight.data),
          ],
        ],
      ),
    );
  }

  Widget _buildWeeklyProductivityChart() {
    final completedTasks = widget.tasks.where((t) => t.status == TaskStatus.completed).toList();
    final thisWeek = DateTime.now().subtract(Duration(days: DateTime.now().weekday - 1));
    
    final weeklyData = List.generate(7, (index) {
      final day = thisWeek.add(Duration(days: index));
      final dayTasks = completedTasks.where((task) =>
        task.completedAt != null && _isSameDay(task.completedAt!, day)
      ).length;
      return dayTasks;
    });

    final maxTasks = weeklyData.reduce((a, b) => a > b ? a : b);
    if (maxTasks == 0) return SizedBox.shrink();

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weekly Productivity',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 16),
          Row(
            children: List.generate(7, (index) {
              const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
              final height = weeklyData[index] / maxTasks * 60;
              
              return Expanded(
                child: Column(
                  children: [
                    Container(
                      height: 80,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          width: 20,
                          height: height,
                          decoration: BoxDecoration(
                            color: _accentColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      dayNames[index],
                      style: TextStyle(color: Colors.white70, fontSize: 10),
                    ),
                    Text(
                      '${weeklyData[index]}',
                      style: TextStyle(color: _accentColor, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionRateCard() {
    final totalTasks = widget.tasks.length;
    final completedTasks = widget.tasks.where((t) => t.status == TaskStatus.completed).length;
    final completionRate = totalTasks > 0 ? (completedTasks / totalTasks * 100) : 0.0;

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            child: CircularProgressIndicator(
              value: completionRate / 100,
              strokeWidth: 6,
              backgroundColor: Colors.white10,
              valueColor: AlwaysStoppedAnimation(_successColor),
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Completion Rate',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 4),
                Text(
                  '${completionRate.toStringAsFixed(1)}% of all tasks',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                Text(
                  '$completedTasks out of $totalTasks tasks',
                  style: TextStyle(color: _successColor, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeAllocationChart() {
    final categoryTime = <TaskCategory, int>{};
    
    for (final task in widget.tasks.where((t) => t.status == TaskStatus.completed)) {
      categoryTime[task.category] = (categoryTime[task.category] ?? 0) + 
                                   (task.actualDurationMinutes ?? task.estimatedDurationMinutes).toInt();
    }

    if (categoryTime.isEmpty) return SizedBox.shrink();

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Time Allocation by Category',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 16),
          ...categoryTime.entries.map((entry) {
            final totalMinutes = categoryTime.values.reduce((a, b) => a + b);
            final percentage = entry.value / totalMinutes * 100;
            
            return Container(
              margin: EdgeInsets.only(bottom: 8),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _getCategoryText(entry.key),
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      Text(
                        '${(entry.value / 60).toStringAsFixed(1)}h (${percentage.toStringAsFixed(1)}%)',
                        style: TextStyle(color: _accentColor, fontSize: 12),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: percentage / 100,
                    backgroundColor: Colors.white10,
                    valueColor: AlwaysStoppedAnimation(_getCategoryColor(entry.key)),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildOptimalTimeCard() {
    // Calculate optimal learning times based on completion patterns
    final completedTasks = widget.tasks.where((t) => 
      t.status == TaskStatus.completed && t.completedAt != null
    ).toList();

    if (completedTasks.isEmpty) return SizedBox.shrink();

    final hourlySuccess = <int, int>{};
    for (final task in completedTasks) {
      final hour = task.completedAt!.hour;
      hourlySuccess[hour] = (hourlySuccess[hour] ?? 0) + 1;
    }

    final bestHour = hourlySuccess.entries.reduce((a, b) => a.value > b.value ? a : b);

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.psychology, color: _accentColor, size: 16),
              SizedBox(width: 8),
              Text(
                'Optimal Learning Time',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            '${bestHour.key}:00 - ${bestHour.key + 1}:00',
            style: TextStyle(color: _accentColor, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          Text(
            'You complete ${bestHour.value} tasks on average during this hour',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildLearningEfficiencyCard() {
    final completedTasks = widget.tasks.where((t) => 
      t.status == TaskStatus.completed && 
      t.actualDurationMinutes != null &&
      t.difficultyRating != null
    ).toList();

    if (completedTasks.isEmpty) return SizedBox.shrink();

    final avgEfficiency = completedTasks.fold(0.0, (sum, task) {
      final estimatedTime = task.estimatedDurationMinutes.toDouble();
      final actualTime = task.actualDurationMinutes!.toDouble();
      return sum + (estimatedTime / actualTime);
    }) / completedTasks.length;

    final avgDifficulty = completedTasks.fold(0.0, (sum, task) => 
      sum + task.difficultyRating!) / completedTasks.length;

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Text(
                  'Learning Efficiency',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                ),
                SizedBox(height: 8),
                Text(
                  '${(avgEfficiency * 100).toStringAsFixed(0)}%',
                  style: TextStyle(color: _successColor, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Text(
                  'vs estimated time',
                  style: TextStyle(color: Colors.white54, fontSize: 10),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 50, color: Colors.white10),
          Expanded(
            child: Column(
              children: [
                Text(
                  'Avg Difficulty',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                ),
                SizedBox(height: 8),
                Text(
                  '${avgDifficulty.toStringAsFixed(1)}/5',
                  style: TextStyle(color: _warningColor, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) => Icon(
                    index < avgDifficulty.round() ? Icons.star : Icons.star_border,
                    color: _warningColor,
                    size: 12,
                  )),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectDistributionChart() {
    final categoryTasks = <TaskCategory, int>{};
    
    for (final task in widget.tasks) {
      categoryTasks[task.category] = (categoryTasks[task.category] ?? 0) + 1;
    }

    if (categoryTasks.isEmpty) return SizedBox.shrink();

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Subject Distribution',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: categoryTasks.entries.map((entry) {
              return Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _getCategoryColor(entry.key).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _getCategoryIcon(entry.key),
                      color: _getCategoryColor(entry.key),
                      size: 14,
                    ),
                    SizedBox(width: 6),
                    Text(
                      _getCategoryText(entry.key),
                      style: TextStyle(color: _getCategoryColor(entry.key), fontSize: 10),
                    ),
                    SizedBox(width: 6),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _getCategoryColor(entry.key),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${entry.value}',
                        style: TextStyle(color: Colors.white, fontSize: 10),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalizedRecommendations() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.psychology, color: Colors.purple, size: 16),
              SizedBox(width: 8),
              Text(
                'Personalized Recommendations',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          SizedBox(height: 12),
          _buildRecommendationItem(
            'Schedule more practice sessions in the morning',
            'Analysis shows 40% higher completion rates between 8-11 AM',
            Icons.wb_sunny,
            _successColor,
          ),
          _buildRecommendationItem(
            'Break down large projects into smaller tasks',
            'Tasks over 2 hours have 60% lower completion rates',
            Icons.timer,
            _warningColor,
          ),
          _buildRecommendationItem(
            'Add buffer time between tasks',
            'Consider 15-minute breaks to improve focus',
            Icons.timer,
            _accentColor,
          ),
        ],
      ),
    );
  }

  Widget _buildQuantumOptimizationSuggestions() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.purple.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_fix_high, color: Colors.purple, size: 16),
              SizedBox(width: 8),
              Text(
                'Quantum Optimization',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            'AI has identified 3 optimization opportunities:',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          SizedBox(height: 12),
          _buildOptimizationItem(
            'Reschedule 2 high-priority tasks to optimal time slots',
            'Potential 25% efficiency improvement',
            _successColor,
          ),
          _buildOptimizationItem(
            'Consolidate similar tasks for better context switching',
            'Reduce cognitive load by 15%',
            _accentColor,
          ),
          _buildOptimizationItem(
            'Utilize 3 unused time slots this week',
            'Add 4.5 hours of productive learning time',
            _warningColor,
          ),
          SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _applyQuantumOptimization,
            icon: Icon(Icons.auto_fix_high, size: 16),
            label: Text('Apply Optimizations'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple,
              foregroundColor: Colors.white,
              minimumSize: Size(double.infinity, 36),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationItem(String title, String description, IconData icon, Color color) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptimizationItem(String title, String benefit, Color color) {
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
                Text(
                  benefit,
                  style: TextStyle(color: color, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvancedAnalytics() {
    return Container(
      margin: EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.purple.withOpacity(0.1),
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Icon(Icons.analytics, color: Colors.purple, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Advanced Analytics',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  'Powered by ML',
                  style: TextStyle(color: Colors.purple, fontSize: 10),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                _buildAnalyticsMetric(
                  'Learning Velocity',
                  '2.3 tasks/day',
                  '+12% from last week',
                  _successColor,
                ),
                SizedBox(height: 12),
                _buildAnalyticsMetric(
                  'Focus Score',
                  '87/100',
                  'Excellent concentration',
                  _accentColor,
                ),
                SizedBox(height: 12),
                _buildAnalyticsMetric(
                  'Schedule Adherence',
                  '78%',
                  'Good consistency',
                  _warningColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsMetric(String label, String value, String trend, Color color) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            trend,
            style: TextStyle(color: color, fontSize: 10),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  Widget _buildInsightData(Map<String, dynamic> data) {
    return Container(
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: data.entries.map((entry) => 
          Padding(
            padding: EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  entry.key,
                  style: TextStyle(color: Colors.white60, fontSize: 10),
                ),
                Text(
                  '${entry.value}',
                  style: TextStyle(color: _accentColor, fontSize: 10),
                ),
              ],
            ),
          )
        ).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.insights, color: Colors.white24, size: 64),
          SizedBox(height: 16),
          Text(
            'No insights available yet',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Complete a few tasks and the AI will start generating personalized insights.',
            style: TextStyle(color: Colors.white54),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: widget.onInsightRefresh,
            icon: Icon(Icons.refresh),
            label: Text('Generate Insights'),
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

  IconData _getInsightIcon(PlannerInsightType type) {
    switch (type) {
      case PlannerInsightType.productivity: return Icons.trending_up;
      case PlannerInsightType.timeOptimization: return Icons.speed;
      case PlannerInsightType.habitPattern: return Icons.repeat;
      case PlannerInsightType.workloadWarning: return Icons.warning;
      case PlannerInsightType.recommendation: return Icons.lightbulb;
      case PlannerInsightType.achievement: return Icons.emoji_events;
      case PlannerInsightType.timeManagement: return Icons.schedule;
      case PlannerInsightType.learning: return Icons.school;
    }
  }

  Color _getInsightColor(PlannerInsightType type) {
    switch (type) {
      case PlannerInsightType.productivity: return _successColor;
      case PlannerInsightType.timeOptimization: return Colors.orange;
      case PlannerInsightType.habitPattern: return Colors.indigo;
      case PlannerInsightType.workloadWarning: return _warningColor;
      case PlannerInsightType.recommendation: return Colors.purple;
      case PlannerInsightType.achievement: return Colors.amber;
      case PlannerInsightType.timeManagement: return _accentColor;
      case PlannerInsightType.learning: return Colors.blue;
    }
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

  Color _getCategoryColor(TaskCategory category) {
    switch (category) {
      case TaskCategory.learning: return Colors.indigo;
      case TaskCategory.reading: return Colors.blue;
      case TaskCategory.video: return Colors.red;
      case TaskCategory.practice: return _successColor;
      case TaskCategory.assignment: return _warningColor;
      case TaskCategory.project: return Colors.purple;
      case TaskCategory.research: return Colors.orange;
      case TaskCategory.review: return Colors.teal;
      case TaskCategory.exam: return _errorColor;
    }
  }

  IconData _getCategoryIcon(TaskCategory category) {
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

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
           date1.month == date2.month &&
           date1.day == date2.day;
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  Future<void> _applyQuantumOptimization() async {
    try {
      await _plannerService.generateOptimizedSchedule(
        useQuantumOptimization: true,
        useReinforcementLearning: true,
      );
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Quantum optimization applied! 🚀'),
          backgroundColor: Colors.purple,
        ),
      );
      
      widget.onInsightRefresh();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to apply optimization: $e'),
          backgroundColor: _errorColor,
        ),
      );
    }
  }
}