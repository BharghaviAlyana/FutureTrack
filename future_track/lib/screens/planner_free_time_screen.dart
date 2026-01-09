// Planner Free Time Screen - Manage available time slots
import 'package:flutter/material.dart';
import '../models/planner_models.dart';
import '../services/planner_service.dart';

class PlannerFreeTimeScreen extends StatefulWidget {
  final List<FreeTimeSlot> freeTimeSlots;
  final Function(FreeTimeSlot) onSlotAdded;
  final Function(FreeTimeSlot) onSlotUpdated;
  final Function(String) onSlotDeleted;

  const PlannerFreeTimeScreen({
    Key? key,
    required this.freeTimeSlots,
    required this.onSlotAdded,
    required this.onSlotUpdated,
    required this.onSlotDeleted,
  }) : super(key: key);

  @override
  _PlannerFreeTimeScreenState createState() => _PlannerFreeTimeScreenState();
}

class _PlannerFreeTimeScreenState extends State<PlannerFreeTimeScreen> {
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
          _buildWeeklyOverview(),
          Expanded(child: _buildFreeTimeSlotsList()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _accentColor,
        onPressed: _showAddSlotDialog,
        icon: Icon(Icons.add),
        label: Text('Add Free Time'),
      ),
    );
  }

  Widget _buildHeader() {
    final totalHours = widget.freeTimeSlots.fold(0.0, (sum, slot) {
      final duration = slot.endTime.hour - slot.startTime.hour +
                      (slot.endTime.minute - slot.startTime.minute) / 60.0;
      return sum + (duration * slot.weekdays.length);
    });

    return Container(
      padding: EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Free Time Schedule',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${totalHours.toStringAsFixed(1)} hours/week available',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _surfaceColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  '${widget.freeTimeSlots.length}',
                  style: TextStyle(
                    color: _accentColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Time Slots',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyOverview() {
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weekly Overview',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 12),
          Row(
            children: dayNames.map((dayName) {
              final dayIndex = dayNames.indexOf(dayName) + 1;
              final hasSlots = widget.freeTimeSlots.any(
                (slot) => slot.weekdays.contains(dayIndex)
              );
              final daySlots = widget.freeTimeSlots.where(
                (slot) => slot.weekdays.contains(dayIndex)
              ).toList();
              
              return Expanded(
                child: _buildDayColumn(dayName, dayIndex, hasSlots, daySlots),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDayColumn(String dayName, int dayIndex, bool hasSlots, List<FreeTimeSlot> daySlots) {
    final totalMinutes = daySlots.fold(0, (sum, slot) {
      final duration = (slot.endTime.hour - slot.startTime.hour) * 60 +
                      (slot.endTime.minute - slot.startTime.minute);
      return sum + duration;
    });
    
    final hours = totalMinutes / 60.0;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: [
          Text(
            dayName,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Container(
            height: 60,
            width: double.infinity,
            decoration: BoxDecoration(
              color: hasSlots ? _accentColor.withOpacity(0.2) : Colors.white10,
              borderRadius: BorderRadius.circular(8),
              border: hasSlots ? Border.all(color: _accentColor, width: 1) : null,
            ),
            child: hasSlots
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${daySlots.length}',
                        style: TextStyle(
                          color: _accentColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${hours.toStringAsFixed(1)}h',
                        style: TextStyle(
                          color: _accentColor,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  )
                : Icon(
                    Icons.event_busy,
                    color: Colors.white24,
                    size: 20,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFreeTimeSlotsList() {
    if (widget.freeTimeSlots.isEmpty) {
      return _buildEmptyState();
    }

    // Group slots by time for better organization
    final groupedSlots = <String, List<FreeTimeSlot>>{};
    
    for (final slot in widget.freeTimeSlots) {
      final timeKey = '${_formatTime(slot.startTime)} - ${_formatTime(slot.endTime)}';
      groupedSlots[timeKey] = groupedSlots[timeKey] ?? [];
      groupedSlots[timeKey]!.add(slot);
    }

    return Container(
      margin: EdgeInsets.all(16),
      child: ListView.builder(
        itemCount: groupedSlots.length,
        itemBuilder: (context, index) {
          final timeSlot = groupedSlots.keys.elementAt(index);
          final slots = groupedSlots[timeSlot]!;
          
          return _buildTimeSlotGroup(timeSlot, slots);
        },
      ),
    );
  }

  Widget _buildTimeSlotGroup(String timeSlot, List<FreeTimeSlot> slots) {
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
              color: _accentColor.withOpacity(0.1),
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Icon(Icons.access_time, color: _accentColor, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    timeSlot,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${slots.length} slot${slots.length == 1 ? '' : 's'}',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          ...slots.map((slot) => _buildFreeTimeSlotCard(slot)),
        ],
      ),
    );
  }

  Widget _buildFreeTimeSlotCard(FreeTimeSlot slot) {
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final selectedDays = slot.weekdays.map((day) => dayNames[day - 1]).toList();
    
    final duration = (slot.endTime.hour - slot.startTime.hour) * 60 +
                    (slot.endTime.minute - slot.startTime.minute);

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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      slot.title,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (slot.description.isNotEmpty) ...[
                      SizedBox(height: 4),
                      Text(
                        slot.description,
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: Colors.white70),
                color: _primaryColor,
                onSelected: (value) => _handleSlotAction(value, slot),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, color: _accentColor, size: 16),
                        SizedBox(width: 8),
                        Text('Edit', style: TextStyle(color: Colors.white)),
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
                    value: 'toggle',
                    child: Row(
                      children: [
                        Icon(
                          slot.isActive ? Icons.pause : Icons.play_arrow,
                          color: slot.isActive ? _warningColor : _successColor,
                          size: 16,
                        ),
                        SizedBox(width: 8),
                        Text(
                          slot.isActive ? 'Disable' : 'Enable',
                          style: TextStyle(color: Colors.white),
                        ),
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
                ],
              ),
            ],
          ),
          SizedBox(height: 12),
          Row(
            children: [
              _buildInfoChip(
                icon: Icons.schedule,
                label: '${duration} min',
                color: _accentColor,
              ),
              SizedBox(width: 8),
              _buildInfoChip(
                icon: Icons.calendar_today,
                label: '${slot.weekdays.length} days',
                color: Colors.blue,
              ),
              if (!slot.isActive) ...[
                SizedBox(width: 8),
                _buildInfoChip(
                  icon: Icons.pause_circle,
                  label: 'Disabled',
                  color: _warningColor,
                ),
              ],
            ],
          ),
          SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: selectedDays.map((day) => _buildDayChip(day)).toList(),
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

  Widget _buildDayChip(String day) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _accentColor.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        day,
        style: TextStyle(
          color: _accentColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.access_time, color: Colors.white24, size: 64),
          SizedBox(height: 16),
          Text(
            'No free time slots defined',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Add your available time slots so AI can schedule your learning tasks optimally.',
            style: TextStyle(color: Colors.white54),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showAddSlotDialog,
            icon: Icon(Icons.add),
            label: Text('Add First Time Slot'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _accentColor,
              foregroundColor: Colors.white,
            ),
          ),
          SizedBox(height: 16),
          _buildQuickAddButtons(),
        ],
      ),
    );
  }

  Widget _buildQuickAddButtons() {
    return Column(
      children: [
        Text('Quick Templates:', style: TextStyle(color: Colors.white70, fontSize: 12)),
        SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            _buildQuickAddButton('Morning Study', TimeOfDay(hour: 8, minute: 0), TimeOfDay(hour: 10, minute: 0), [1, 2, 3, 4, 5]),
            _buildQuickAddButton('Lunch Break', TimeOfDay(hour: 12, minute: 0), TimeOfDay(hour: 13, minute: 0), [1, 2, 3, 4, 5]),
            _buildQuickAddButton('Evening Study', TimeOfDay(hour: 19, minute: 0), TimeOfDay(hour: 21, minute: 0), [1, 2, 3, 4, 5]),
            _buildQuickAddButton('Weekend Morning', TimeOfDay(hour: 9, minute: 0), TimeOfDay(hour: 12, minute: 0), [6, 7]),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickAddButton(String title, TimeOfDay start, TimeOfDay end, List<int> weekdays) {
    return OutlinedButton(
      onPressed: () => _addQuickSlot(title, start, end, weekdays),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: _accentColor.withOpacity(0.5)),
      ),
      child: Text(
        title,
        style: TextStyle(color: _accentColor, fontSize: 12),
      ),
    );
  }

  // Helper Methods

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  void _handleSlotAction(String action, FreeTimeSlot slot) {
    switch (action) {
      case 'edit':
        _showEditSlotDialog(slot);
        break;
      case 'duplicate':
        _duplicateSlot(slot);
        break;
      case 'toggle':
        _toggleSlot(slot);
        break;
      case 'delete':
        _deleteSlot(slot);
        break;
    }
  }

  void _showAddSlotDialog() {
    showDialog(
      context: context,
      builder: (context) => _FreeTimeSlotDialog(
        onSlotSaved: widget.onSlotAdded,
      ),
    );
  }

  void _showEditSlotDialog(FreeTimeSlot slot) {
    showDialog(
      context: context,
      builder: (context) => _FreeTimeSlotDialog(
        slot: slot,
        onSlotSaved: widget.onSlotUpdated,
      ),
    );
  }

  void _addQuickSlot(String title, TimeOfDay start, TimeOfDay end, List<int> weekdays) {
    final slot = FreeTimeSlot(
      id: 'slot_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      description: 'Auto-generated time slot',
      startTime: start,
      endTime: end,
      weekdays: weekdays,
      isActive: true,
      createdAt: DateTime.now(),
    );
    
    widget.onSlotAdded(slot);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title slot added successfully!'),
        backgroundColor: _successColor,
      ),
    );
  }

  void _duplicateSlot(FreeTimeSlot slot) {
    final duplicatedSlot = slot.copyWith(
      id: 'slot_${DateTime.now().millisecondsSinceEpoch}',
      title: '${slot.title} (Copy)',
      createdAt: DateTime.now(),
    );
    
    widget.onSlotAdded(duplicatedSlot);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Time slot duplicated successfully'),
        backgroundColor: _accentColor,
      ),
    );
  }

  void _toggleSlot(FreeTimeSlot slot) {
    final updatedSlot = slot.copyWith(isActive: !slot.isActive);
    widget.onSlotUpdated(updatedSlot);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Time slot ${slot.isActive ? 'disabled' : 'enabled'}'),
        backgroundColor: slot.isActive ? _warningColor : _successColor,
      ),
    );
  }

  void _deleteSlot(FreeTimeSlot slot) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _surfaceColor,
        title: Text('Delete Time Slot', style: TextStyle(color: Colors.white)),
        content: Text(
          'Are you sure you want to delete "${slot.title}"? This will affect future schedule optimizations.',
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
              widget.onSlotDeleted(slot.id);
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Time slot deleted'),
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
}

// Free Time Slot Form Dialog
class _FreeTimeSlotDialog extends StatefulWidget {
  final FreeTimeSlot? slot;
  final Function(FreeTimeSlot) onSlotSaved;

  const _FreeTimeSlotDialog({
    Key? key,
    this.slot,
    required this.onSlotSaved,
  }) : super(key: key);

  @override
  _FreeTimeSlotDialogState createState() => _FreeTimeSlotDialogState();
}

class _FreeTimeSlotDialogState extends State<_FreeTimeSlotDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  
  TimeOfDay _startTime = TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = TimeOfDay(hour: 11, minute: 0);
  Set<int> _selectedWeekdays = {1, 2, 3, 4, 5}; // Monday to Friday
  bool _isActive = true;
  
  final Color _surfaceColor = Color(0xFF2D3748);
  final Color _accentColor = Color(0xFF4FD1C7);

  @override
  void initState() {
    super.initState();
    if (widget.slot != null) {
      _titleController.text = widget.slot!.title;
      _descriptionController.text = widget.slot!.description;
      _startTime = widget.slot!.startTime;
      _endTime = widget.slot!.endTime;
      _selectedWeekdays = Set.from(widget.slot!.weekdays);
      _isActive = widget.slot!.isActive;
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
                widget.slot != null ? 'Edit Time Slot' : 'Add Free Time Slot',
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
                        label: 'Slot Title',
                        validator: (value) => value?.isEmpty ?? true ? 'Title is required' : null,
                      ),
                      SizedBox(height: 16),
                      _buildTextField(
                        controller: _descriptionController,
                        label: 'Description (optional)',
                        maxLines: 2,
                      ),
                      SizedBox(height: 16),
                      _buildTimePickers(),
                      SizedBox(height: 16),
                      _buildWeekdaySelector(),
                      SizedBox(height: 16),
                      _buildActiveToggle(),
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
                    onPressed: _saveSlot,
                    style: ElevatedButton.styleFrom(backgroundColor: _accentColor),
                    child: Text(widget.slot != null ? 'Update' : 'Add Slot'),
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
        labelStyle: TextStyle(color: Colors.white70),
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

  Widget _buildTimePickers() {
    return Row(
      children: [
        Expanded(
          child: _buildTimePicker(
            label: 'Start Time',
            time: _startTime,
            onChanged: (time) => setState(() => _startTime = time),
          ),
        ),
        SizedBox(width: 16),
        Expanded(
          child: _buildTimePicker(
            label: 'End Time',
            time: _endTime,
            onChanged: (time) => setState(() => _endTime = time),
          ),
        ),
      ],
    );
  }

  Widget _buildTimePicker({
    required String label,
    required TimeOfDay time,
    required Function(TimeOfDay) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.white70)),
        SizedBox(height: 8),
        OutlinedButton(
          onPressed: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: time,
            );
            if (picked != null) onChanged(picked);
          },
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: Colors.white30),
          ),
          child: Text(
            '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildWeekdaySelector() {
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Days of Week', style: TextStyle(color: Colors.white70)),
        SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(7, (index) {
            final dayIndex = index + 1;
            final isSelected = _selectedWeekdays.contains(dayIndex);
            
            return FilterChip(
              label: Text(dayNames[index]),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _selectedWeekdays.add(dayIndex);
                  } else {
                    _selectedWeekdays.remove(dayIndex);
                  }
                });
              },
              selectedColor: _accentColor.withOpacity(0.3),
              checkmarkColor: _accentColor,
              labelStyle: TextStyle(
                color: isSelected ? _accentColor : Colors.white70,
              ),
              backgroundColor: Colors.white10,
            );
          }),
        ),
      ],
    );
  }

  Widget _buildActiveToggle() {
    return Row(
      children: [
        Text('Active', style: TextStyle(color: Colors.white70)),
        Spacer(),
        Switch(
          value: _isActive,
          onChanged: (value) => setState(() => _isActive = value),
          activeColor: _accentColor,
        ),
      ],
    );
  }

  void _saveSlot() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedWeekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select at least one day'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final slot = widget.slot?.copyWith(
      title: _titleController.text,
      description: _descriptionController.text,
      startTime: _startTime,
      endTime: _endTime,
      weekdays: _selectedWeekdays.toList()..sort(),
      isActive: _isActive,
    ) ?? FreeTimeSlot(
      id: 'slot_${DateTime.now().millisecondsSinceEpoch}',
      title: _titleController.text,
      description: _descriptionController.text,
      startTime: _startTime,
      endTime: _endTime,
      weekdays: _selectedWeekdays.toList()..sort(),
      isActive: _isActive,
      createdAt: DateTime.now(),
    );

    widget.onSlotSaved(slot);
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}