import 'package:flutter/material.dart';
import '../../../models/activity_category.dart';
import '../../../models/activity_log.dart';
import '../utils/timeline_layout_helper.dart';
import 'activity_card_cell.dart';
import 'calendar_date_header.dart';
import 'timeline_hour_cell.dart';

/// Single-day calendar page rendering the date header, 24-hour grid, and positioned activity cards.
/// Manages its own [ScrollController] lifecycle to prevent leaks across rebuilds.
class CalendarDayPage extends StatefulWidget {
  final DateTime pageDate;
  final List<ActivityLog> pageActivities;
  final List<ActivityCategory> categories;
  final int? selectedHour;
  final bool isFullHourSelected;
  final double initialScrollOffset;
  final ValueChanged<double> onScrollOffsetChanged;
  final ValueChanged<DateTime> onDateSelected;
  final VoidCallback onPrevDay;
  final VoidCallback onNextDay;
  final ValueChanged<int> onSelectFullHour;
  final ValueChanged<int> onSelectRemainingSlot;
  final ValueChanged<ActivityLog> onActivityTap;
  final ValueChanged<ActivityLog> onActivityDelete;

  const CalendarDayPage({
    super.key,
    required this.pageDate,
    required this.pageActivities,
    required this.categories,
    required this.selectedHour,
    required this.isFullHourSelected,
    required this.initialScrollOffset,
    required this.onScrollOffsetChanged,
    required this.onDateSelected,
    required this.onPrevDay,
    required this.onNextDay,
    required this.onSelectFullHour,
    required this.onSelectRemainingSlot,
    required this.onActivityTap,
    required this.onActivityDelete,
  });

  @override
  State<CalendarDayPage> createState() => _CalendarDayPageState();
}

class _CalendarDayPageState extends State<CalendarDayPage> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController(
      initialScrollOffset: widget.initialScrollOffset,
    );
  }

  @override
  void didUpdateWidget(covariant CalendarDayPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pageDate != oldWidget.pageDate &&
        _scrollController.hasClients &&
        (_scrollController.offset - widget.initialScrollOffset).abs() > 0.5) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          _scrollController.jumpTo(widget.initialScrollOffset);
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final positionedActivities =
        TimelineLayoutHelper.calculateOverlapPositions(widget.pageActivities);

    return Column(
      children: [
        CalendarDateHeader(
          pageDate: widget.pageDate,
          onDateSelected: widget.onDateSelected,
          onPrevDay: widget.onPrevDay,
          onNextDay: widget.onNextDay,
        ),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: (scrollNotification) {
              if (scrollNotification is ScrollUpdateNotification &&
                  scrollNotification.metrics.axis == Axis.vertical) {
                widget.onScrollOffsetChanged(scrollNotification.metrics.pixels);
              }
              return false;
            },
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.only(
                top: 12.0,
                bottom: 24.0,
                left: 6.0,
                right: 6.0,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final gridContentWidth =
                      constraints.maxWidth - TimelineLayoutHelper.timeLabelWidth;

                  return Stack(
                    children: [
                      Column(
                        children: List.generate(24, (hour) {
                          return TimelineHourCell(
                            hour: hour,
                            pageActivities: widget.pageActivities,
                            pageDate: widget.pageDate,
                            selectedHour: widget.selectedHour,
                            isFullHourSelected: widget.isFullHourSelected,
                            onSelectFullHour: () =>
                                widget.onSelectFullHour(hour),
                            onSelectRemainingSlot: () =>
                                widget.onSelectRemainingSlot(hour),
                          );
                        }),
                      ),
                      ...positionedActivities.map((pos) {
                        return ActivityCardCell(
                          pos: pos,
                          pageDate: widget.pageDate,
                          gridContentWidth: gridContentWidth,
                          categories: widget.categories,
                          onTap: () => widget.onActivityTap(pos.activity),
                          onDelete: () => widget.onActivityDelete(pos.activity),
                        );
                      }),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
