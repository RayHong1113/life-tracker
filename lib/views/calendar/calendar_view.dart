import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/activity_log.dart';
import '../../providers/activity_provider.dart';
import '../../widgets/confirm_delete_dialog.dart';
import 'add_activity_screen.dart';
import 'utils/timeline_layout_helper.dart';
import 'widgets/calendar_day_page.dart';

class CalendarView extends StatefulWidget {
  const CalendarView({super.key});

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  static const int _basePageOffset = 10000;

  final DateTime _initialDate = DateTime.now();
  late final PageController _pageController =
      PageController(initialPage: _basePageOffset);

  int? _selectedHour;
  bool _isFullHourSelected = false;
  bool _isAnimatingPage = false;
  double _currentScrollOffset = 0.0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  DateTime _getDateFromPageIndex(int index) {
    final dayDifference = index - _basePageOffset;
    return DateTime(
      _initialDate.year,
      _initialDate.month,
      _initialDate.day + dayDifference,
    );
  }

  int _getPageIndexFromDate(DateTime date) {
    // Use UTC calendar dates to compute exact calendar day difference without DST/timezone drift
    final initialUtc =
        DateTime.utc(_initialDate.year, _initialDate.month, _initialDate.day);
    final targetUtc = DateTime.utc(date.year, date.month, date.day);
    return _basePageOffset + targetUtc.difference(initialUtc).inDays;
  }

  void _syncPageController(int targetPageIndex) {
    if (!_pageController.hasClients || _isAnimatingPage) return;
    final currentPage = _pageController.page?.round() ?? _basePageOffset;
    if (currentPage == targetPageIndex) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_pageController.hasClients || _isAnimatingPage) return;
      final curr = _pageController.page?.round() ?? _basePageOffset;
      if (curr != targetPageIndex) {
        _pageController.jumpToPage(targetPageIndex);
      }
    });
  }

  Future<void> _animateToDate(
    DateTime targetDate,
    ActivityProvider provider,
  ) async {
    if (_isAnimatingPage) return;
    _isAnimatingPage = true;
    provider.setSelectedDate(targetDate);

    if (_pageController.hasClients) {
      await _pageController.animateToPage(
        _getPageIndexFromDate(targetDate),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    }
    _isAnimatingPage = false;
  }

  void _shiftDay(DateTime baseDate, int deltaDays, ActivityProvider provider) {
    _animateToDate(
      DateTime(baseDate.year, baseDate.month, baseDate.day + deltaDays),
      provider,
    );
  }

  void _selectHour(int hour, {required bool isFullHour}) {
    setState(() {
      _selectedHour = hour;
      _isFullHourSelected = isFullHour;
    });
  }

  Future<void> _safeDeleteActivity(
    ActivityProvider provider,
    ActivityLog activity,
  ) async {
    final confirm = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete Activity?',
      content: Text.rich(
        TextSpan(
          style: const TextStyle(
            fontSize: 13,
            height: 1.4,
            color: Colors.black87,
          ),
          children: [
            const TextSpan(text: 'Are you sure you want to delete '),
            TextSpan(
              text: activity.title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: activity.color,
              ),
            ),
            const TextSpan(text: '?'),
          ],
        ),
      ),
    );

    if (confirm) {
      await provider.deleteActivity(activity.id);
    }
  }

  void _openActivityEditor({
    required DateTime selectedDate,
    DateTime? initialStartTime,
    ActivityLog? existingActivity,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddActivityScreen(
          selectedDate: selectedDate,
          initialStartTime: initialStartTime,
          existingActivity: existingActivity,
        ),
      ),
    );
  }

  void _handleAddActivity(ActivityProvider provider, DateTime selectedDate) {
    DateTime? smartStartTime;
    if (_selectedHour != null) {
      if (_isFullHourSelected) {
        smartStartTime = DateTime(
          selectedDate.year,
          selectedDate.month,
          selectedDate.day,
          _selectedHour!,
          0,
        );
      } else {
        final currentActivities =
            provider.getActivitiesForDateSync(selectedDate);
        smartStartTime = TimelineLayoutHelper.getSmartStartTime(
          selectedDate,
          _selectedHour!,
          currentActivities,
        );
      }
    }

    _openActivityEditor(
      selectedDate: selectedDate,
      initialStartTime: smartStartTime,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ActivityProvider>(context);
    final selectedDate = provider.selectedDate;
    _syncPageController(_getPageIndexFromDate(selectedDate));

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: PageView.builder(
          controller: _pageController,
          onPageChanged: (pageIndex) {
            if (!_isAnimatingPage) {
              provider.setSelectedDate(_getDateFromPageIndex(pageIndex));
            }
          },
          itemBuilder: (context, pageIndex) {
            final pageDate = _getDateFromPageIndex(pageIndex);

            return CalendarDayPage(
              key: ValueKey(pageIndex),
              pageDate: pageDate,
              pageActivities: provider.getActivitiesForDateSync(pageDate),
              categories: provider.categories,
              selectedHour: _selectedHour,
              isFullHourSelected: _isFullHourSelected,
              initialScrollOffset: _currentScrollOffset,
              onScrollOffsetChanged: (offset) => _currentScrollOffset = offset,
              onDateSelected: (newDate) => _animateToDate(newDate, provider),
              onPrevDay: () => _shiftDay(pageDate, -1, provider),
              onNextDay: () => _shiftDay(pageDate, 1, provider),
              onSelectFullHour: (hour) => _selectHour(hour, isFullHour: true),
              onSelectRemainingSlot: (hour) =>
                  _selectHour(hour, isFullHour: false),
              onActivityTap: (activity) => _openActivityEditor(
                selectedDate: provider.selectedDate,
                existingActivity: activity,
              ),
              onActivityDelete: (activity) =>
                  _safeDeleteActivity(provider, activity),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        elevation: 2,
        backgroundColor: const Color(0xFF1A73E8),
        onPressed: () => _handleAddActivity(provider, selectedDate),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
    );
  }
}
