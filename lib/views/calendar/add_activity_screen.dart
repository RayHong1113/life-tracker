import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/activity_category.dart';
import '../../models/activity_log.dart';
import '../../providers/activity_provider.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/confirm_delete_dialog.dart';
import '../../widgets/primary_action_button.dart';
import '../settings/manage_labels_screen.dart';
import 'widgets/activity_category_grid.dart';
import 'widgets/activity_label_selector.dart';
import 'widgets/activity_time_note_card.dart';

class AddActivityScreen extends StatefulWidget {
  final DateTime selectedDate;
  final DateTime? initialStartTime;
  final ActivityLog? existingActivity;

  const AddActivityScreen({
    super.key,
    required this.selectedDate,
    this.initialStartTime,
    this.existingActivity,
  });

  @override
  State<AddActivityScreen> createState() => _AddActivityScreenState();
}

class _AddActivityScreenState extends State<AddActivityScreen> {
  late final TextEditingController _notesController;
  late DateTime _startDateTime;
  late DateTime _endDateTime;

  ActivityCategory? _selectedCategory;
  final Set<String> _selectedLabelNames = {};

  bool get _isEditing => widget.existingActivity != null;

  DateTime _addOneHour(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day, dt.hour + 1, dt.minute);

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  @override
  void initState() {
    super.initState();
    final existing = widget.existingActivity;
    _notesController = TextEditingController(text: existing?.description ?? '');

    if (existing != null) {
      _startDateTime = existing.startTime;
      _endDateTime = existing.endTime ?? _addOneHour(existing.startTime);
      _selectedLabelNames.addAll(existing.labelNames);
      if (existing.labelName != null && existing.labelName!.isNotEmpty) {
        _selectedLabelNames.add(existing.labelName!);
      }
      return;
    }

    final now = DateTime.now();
    final base = widget.initialStartTime ?? widget.selectedDate;
    final isToday = now.year == base.year &&
        now.month == base.month &&
        now.day == base.day;

    _startDateTime = widget.initialStartTime ??
        DateTime(
          base.year,
          base.month,
          base.day,
          isToday ? now.hour : 9,
          isToday ? now.minute : 0,
        );

    final defaultEnd = isToday
        ? DateTime(now.year, now.month, now.day, now.hour, now.minute)
        : _addOneHour(_startDateTime);

    _endDateTime = defaultEnd.isBefore(_startDateTime)
        ? _addOneHour(_startDateTime)
        : defaultEnd;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  ActivityCategory? _resolveCategory(List<ActivityCategory> categories) {
    if (_selectedCategory != null) return _selectedCategory;
    if (categories.isEmpty) return null;
    if (!_isEditing) return categories.first;

    final existing = widget.existingActivity!;
    return categories.firstWhere(
      (cat) =>
          cat.name == existing.title ||
          cat.color.toARGB32() == existing.color.toARGB32(),
      orElse: () => categories.first,
    );
  }

  Future<void> _pickDate({required bool isStart}) async {
    final startDay = _dateOnly(_startDateTime);
    final endDay = _dateOnly(_endDateTime);

    final picked = await showDatePicker(
      context: context,
      initialDate: isStart
          ? startDay
          : (endDay.isBefore(startDay) ? startDay : endDay),
      firstDate: isStart ? DateTime(2020) : startDay,
      lastDate: DateTime(2030),
    );
    if (picked == null) return;

    setState(() {
      if (isStart) {
        _startDateTime = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _startDateTime.hour,
          _startDateTime.minute,
        );
        if (_dateOnly(_endDateTime).isBefore(picked)) {
          _endDateTime = DateTime(
            picked.year,
            picked.month,
            picked.day,
            _endDateTime.hour,
            _endDateTime.minute,
          );
        }
      } else {
        _endDateTime = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _endDateTime.hour,
          _endDateTime.minute,
        );
      }
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _startDateTime : _endDateTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      initialEntryMode: TimePickerEntryMode.dial,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
        child: child!,
      ),
    );
    if (picked == null) return;

    final updated = DateTime(
      current.year,
      current.month,
      current.day,
      picked.hour,
      picked.minute,
    );

    if (!isStart && updated.isBefore(_startDateTime)) {
      if (mounted) {
        AppSnackBar.show(context, 'End time cannot be earlier than start time');
      }
      return;
    }

    setState(() {
      if (isStart) {
        _startDateTime = updated;
      } else {
        _endDateTime = updated;
      }
    });
  }

  void _saveActivity(List<ActivityCategory> categories) {
    final category = _resolveCategory(categories);
    if (category == null) return;

    if (_endDateTime.isBefore(_startDateTime)) {
      AppSnackBar.show(context, 'End time cannot be earlier than start time');
      return;
    }

    final firstLabel =
        _selectedLabelNames.isNotEmpty ? _selectedLabelNames.first : null;

    final activity = ActivityLog(
      id: _isEditing
          ? widget.existingActivity!.id
          : DateTime.now().millisecondsSinceEpoch.toString(),
      title: category.name,
      startTime: _startDateTime,
      endTime: _endDateTime,
      description: _notesController.text.trim(),
      color: category.color,
      labelId: firstLabel,
      labelName: firstLabel,
      labelNames: _selectedLabelNames.toList(),
    );

    final provider = Provider.of<ActivityProvider>(context, listen: false);
    if (_isEditing) {
      provider.updateActivity(activity);
    } else {
      provider.addActivity(activity);
    }

    Navigator.pop(context);
  }

  Future<void> _confirmDelete() async {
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
    final activeCategory = _resolveCategory(categories);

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
          _isEditing ? 'Edit Activity' : 'Add Activity',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          if (_isEditing)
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
                      startDateTime: _startDateTime,
                      endDateTime: _endDateTime,
                      notesController: _notesController,
                      onPickStartDate: () => _pickDate(isStart: true),
                      onPickStartTime: () => _pickTime(isStart: true),
                      onPickEndDate: () => _pickDate(isStart: false),
                      onPickEndTime: () => _pickTime(isStart: false),
                    ),
                    const SizedBox(height: 20),
                    ActivityLabelSelector(
                      labels: provider.labels,
                      selectedLabelNames: _selectedLabelNames,
                      onManageLabelsTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ManageLabelsScreen(),
                          ),
                        );
                      },
                      onToggleLabel: (labelName) {
                        setState(() {
                          if (!_selectedLabelNames.remove(labelName)) {
                            _selectedLabelNames.add(labelName);
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    ActivityCategoryGrid(
                      categories: categories,
                      selectedCategory: activeCategory,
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
                label: _isEditing ? 'Update Activity' : 'Save Activity',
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
