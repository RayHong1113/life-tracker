import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/activity_log.dart';
import '../../models/activity_category.dart';
import '../../providers/activity_provider.dart';
import '../../widgets/confirm_delete_dialog.dart';
import '../../widgets/primary_action_button.dart';
import '../settings/manage_labels_screen.dart';
import 'widgets/activity_time_note_card.dart';
import 'widgets/activity_label_selector.dart';
import 'widgets/activity_category_grid.dart';

class AddActivityScreen extends StatefulWidget {
  final DateTime selectedDate;
  final int? initialHour;
  final DateTime? initialStartTime;
  final ActivityLog? existingActivity;

  const AddActivityScreen({
    super.key,
    required this.selectedDate,
    this.initialHour,
    this.initialStartTime,
    this.existingActivity,
  });

  @override
  State<AddActivityScreen> createState() => _AddActivityScreenState();
}

class _AddActivityScreenState extends State<AddActivityScreen> {
  late final TextEditingController _notesController;

  late DateTime _startDate;
  late TimeOfDay _startTimeOfDay;
  late DateTime _endDate;
  late TimeOfDay _endTimeOfDay;

  ActivityCategory? _selectedCategory;
  final Set<String> _selectedLabelNames = {};

  @override
  void initState() {
    super.initState();
    final isEditing = widget.existingActivity != null;
    final now = DateTime.now();

    _notesController = TextEditingController(
      text: isEditing ? widget.existingActivity!.description : '',
    );

    if (isEditing) {
      final activity = widget.existingActivity!;
      _startDate = DateTime(
        activity.startTime.year,
        activity.startTime.month,
        activity.startTime.day,
      );
      _startTimeOfDay = TimeOfDay.fromDateTime(activity.startTime);

      final end = activity.endTime ??
          DateTime(
            activity.startTime.year,
            activity.startTime.month,
            activity.startTime.day,
            activity.startTime.hour + 1,
            activity.startTime.minute,
          );
      _endDate = DateTime(end.year, end.month, end.day);
      _endTimeOfDay = TimeOfDay.fromDateTime(end);

      _selectedLabelNames.addAll(activity.labelNames);
      if (activity.labelName != null && activity.labelName!.isNotEmpty) {
        _selectedLabelNames.add(activity.labelName!);
      }
    } else {
      final baseDate = widget.initialStartTime != null
          ? DateTime(
              widget.initialStartTime!.year,
              widget.initialStartTime!.month,
              widget.initialStartTime!.day,
            )
          : DateTime(
              widget.selectedDate.year,
              widget.selectedDate.month,
              widget.selectedDate.day,
            );

      final isToday = now.year == baseDate.year &&
          now.month == baseDate.month &&
          now.day == baseDate.day;

      _startDate = baseDate;

      if (isToday) {
        final targetHour =
            widget.initialStartTime?.hour ?? widget.initialHour ?? now.hour;
        final targetMinute = widget.initialStartTime?.minute ?? now.minute;

        _startTimeOfDay = TimeOfDay(hour: targetHour, minute: targetMinute);
        _endDate = baseDate;
        _endTimeOfDay = TimeOfDay.fromDateTime(now);
      } else {
        final targetHour =
            widget.initialStartTime?.hour ?? widget.initialHour ?? 9;
        final targetMinute = widget.initialStartTime?.minute ?? 0;

        _startTimeOfDay = TimeOfDay(hour: targetHour, minute: targetMinute);
        _endDate = baseDate;
        _endTimeOfDay = TimeOfDay(
          hour: (_startTimeOfDay.hour + 1) % 24,
          minute: _startTimeOfDay.minute,
        );
      }

      final startDateTime = DateTime(
        _startDate.year,
        _startDate.month,
        _startDate.day,
        _startTimeOfDay.hour,
        _startTimeOfDay.minute,
      );

      final endDateTime = DateTime(
        _endDate.year,
        _endDate.month,
        _endDate.day,
        _endTimeOfDay.hour,
        _endTimeOfDay.minute,
      );

      if (endDateTime.isBefore(startDateTime)) {
        final adjustedEnd = DateTime(
          startDateTime.year,
          startDateTime.month,
          startDateTime.day,
          startDateTime.hour + 1,
          startDateTime.minute,
        );
        _endDate = DateTime(
          adjustedEnd.year,
          adjustedEnd.month,
          adjustedEnd.day,
        );
        _endTimeOfDay = TimeOfDay.fromDateTime(adjustedEnd);
      }
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<TimeOfDay?> _pickTime(TimeOfDay initial) async {
    return await showTimePicker(
      context: context,
      initialTime: initial,
      initialEntryMode: TimePickerEntryMode.dial,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
        child: child!,
      ),
    );
  }

  Future<void> _handlePickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _startDate = DateTime(picked.year, picked.month, picked.day);
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      });
    }
  }

  Future<void> _handlePickStartTime() async {
    final time = await _pickTime(_startTimeOfDay);
    if (time != null) {
      setState(() => _startTimeOfDay = time);
    }
  }

  Future<void> _handlePickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate.isBefore(_startDate) ? _startDate : _endDate,
      firstDate: _startDate,
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _endDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _handlePickEndTime() async {
    final time = await _pickTime(_endTimeOfDay);
    if (time != null) {
      final newEndDT = DateTime(
        _endDate.year,
        _endDate.month,
        _endDate.day,
        time.hour,
        time.minute,
      );
      final startDT = DateTime(
        _startDate.year,
        _startDate.month,
        _startDate.day,
        _startTimeOfDay.hour,
        _startTimeOfDay.minute,
      );

      if (newEndDT.isBefore(startDT)) {
        _showLightSnackBar('End time cannot be earlier than start time');
        return;
      }

      setState(() => _endTimeOfDay = time);
    }
  }

  /// Displays a compact floating SnackBar notification.
  void _showLightSnackBar(String message) {
    if (!mounted) return;

    // Clear previous SnackBar to avoid stacking notifications on rapid clicks
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.info_outline, color: Colors.white70, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        elevation: 2.0,
        backgroundColor: const Color(0xFF323F4B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.0),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 16.0),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _saveActivity(List<ActivityCategory> categories) async {
    if (categories.isEmpty) return;

    final category = _selectedCategory ?? categories[0];

    final startDateTime = DateTime(
      _startDate.year,
      _startDate.month,
      _startDate.day,
      _startTimeOfDay.hour,
      _startTimeOfDay.minute,
    );

    final endDateTime = DateTime(
      _endDate.year,
      _endDate.month,
      _endDate.day,
      _endTimeOfDay.hour,
      _endTimeOfDay.minute,
    );

    // Validate time order before saving
    if (endDateTime.isBefore(startDateTime)) {
      _showLightSnackBar('End time cannot be earlier than start time');
      return;
    }

    final isEditing = widget.existingActivity != null;
    final firstLabel =
        _selectedLabelNames.isNotEmpty ? _selectedLabelNames.first : null;

    final activity = ActivityLog(
      id: isEditing
          ? widget.existingActivity!.id
          : DateTime.now().millisecondsSinceEpoch.toString(),
      title: category.name,
      startTime: startDateTime,
      endTime: endDateTime,
      description: _notesController.text.trim(),
      color: category.color,
      labelId: firstLabel,
      labelName: firstLabel,
      labelNames: _selectedLabelNames.toList(),
    );

    final provider = Provider.of<ActivityProvider>(context, listen: false);
    if (isEditing) {
      provider.updateActivity(activity);
    } else {
      provider.addActivity(activity);
    }

    if (mounted) {
      Navigator.pop(context);
    }
  }

  void _confirmDelete() async {
    final confirm = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete Activity',
      message: 'Are you sure you want to delete this activity?',
    );

    if (confirm && mounted) {
      final provider = Provider.of<ActivityProvider>(context, listen: false);
      await provider.deleteActivity(widget.existingActivity!.id);
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ActivityProvider>(context);
    final categories = provider.categories;
    final isEditing = widget.existingActivity != null;

    if (categories.isNotEmpty) {
      _selectedCategory ??= categories.firstWhere(
        (cat) =>
            isEditing &&
            (cat.name == widget.existingActivity!.title ||
                cat.color.toARGB32() ==
                    widget.existingActivity!.color.toARGB32()),
        orElse: () => categories[0],
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF1E262C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E262C),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isEditing ? 'Edit Activity' : 'Add Activity',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              tooltip: 'Delete Activity',
              onPressed: _confirmDelete,
            ),
        ],
      ),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ActivityTimeNoteCard(
                      startDate: _startDate,
                      startTime: _startTimeOfDay,
                      endDate: _endDate,
                      endTime: _endTimeOfDay,
                      notesController: _notesController,
                      onPickStartDate: _handlePickStartDate,
                      onPickStartTime: _handlePickStartTime,
                      onPickEndDate: _handlePickEndDate,
                      onPickEndTime: _handlePickEndTime,
                    ),
                    const SizedBox(height: 20),
                    ActivityLabelSelector(
                      labels: provider.labels,
                      selectedLabelNames: _selectedLabelNames,
                      onManageLabelsTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ManageLabelsScreen(),
                          ),
                        );
                        if (mounted) {
                          setState(() {});
                        }
                      },
                      onToggleLabel: (labelName) {
                        setState(() {
                          if (_selectedLabelNames.contains(labelName)) {
                            _selectedLabelNames.remove(labelName);
                          } else {
                            _selectedLabelNames.add(labelName);
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    ActivityCategoryGrid(
                      categories: categories,
                      selectedCategory: _selectedCategory,
                      onSelectCategory: (category) {
                        setState(() => _selectedCategory = category);
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: PrimaryActionButton(
                label: isEditing ? 'Update Activity' : 'Save Activity',
                onPressed: () => _saveActivity(categories),
                elevation: 3.0,
                fontSize: 16.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
