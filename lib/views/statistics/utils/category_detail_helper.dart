import 'dart:math';
import 'package:flutter/material.dart';
import '../../../models/activity_log.dart';
import '../../../providers/settings_provider.dart';
import '../models/category_detail_types.dart';

/// Aggregated statistics and grouped logs computed for a single period in CategoryDetailScreen.
class CategoryDetailPeriodData {
  final List<ActivityLog> categoryLogs;
  final Map<String, List<ActivityLog>> groupedLogs;
  final Duration totalDuration;
  final int dailyAvgMinutes;
  final int excludedCountInPeriod;
  final DateTime allTimeEarliest;
  final Map<int, int> chartMinutes;
  final int barCount;
  final int maxChartMinutes;

  const CategoryDetailPeriodData({
    required this.categoryLogs,
    required this.groupedLogs,
    required this.totalDuration,
    required this.dailyAvgMinutes,
    required this.excludedCountInPeriod,
    required this.allTimeEarliest,
    required this.chartMinutes,
    required this.barCount,
    required this.maxChartMinutes,
  });
}

/// Helper methods for category detail screen calculations, period anchors, and label formatters.
class CategoryDetailHelper {
  /// Returns the start of the week (Monday at 00:00) for a given date.
  static DateTime getStartOfWeek(DateTime date) {
    final dayOfWeek = date.weekday; // 1 = Monday, 7 = Sunday
    return DateTime(
      date.year,
      date.month,
      date.day - (dayOfWeek - 1),
    );
  }

  /// Computes exact calendar days between [from] and [to] using UTC dates to avoid DST drift.
  static int daysBetween(DateTime from, DateTime to) {
    final fromUtc = DateTime.utc(from.year, from.month, from.day);
    final toUtc = DateTime.utc(to.year, to.month, to.day);
    return toUtc.difference(fromUtc).inDays;
  }

  /// Calculates the canonical anchor date for a given granularity.
  static DateTime getPeriodAnchor(
    DateTime date,
    CategoryDetailGranularity gran,
  ) {
    switch (gran) {
      case CategoryDetailGranularity.week:
        return getStartOfWeek(date);
      case CategoryDetailGranularity.month:
        return DateTime(date.year, date.month, 1);
      case CategoryDetailGranularity.year:
        return DateTime(date.year, 1, 1);
      case CategoryDetailGranularity.custom:
      case CategoryDetailGranularity.all:
        return DateTime(2026, 1, 1);
    }
  }

  /// Filters and extracts all available period anchors that contain recorded activity logs for this category.
  static List<DateTime> getAvailablePeriods(
    List<ActivityLog> allLogs,
    CategoryDetailGranularity gran,
    String categoryName,
    DateTime anchorDate,
  ) {
    final categoryLogs = allLogs
        .where(
          (act) =>
              act.title.trim().toLowerCase() ==
              categoryName.trim().toLowerCase(),
        )
        .expand(sliceActivityByDay)
        .toList();

    if (categoryLogs.isEmpty ||
        gran == CategoryDetailGranularity.all ||
        gran == CategoryDetailGranularity.custom) {
      return [getPeriodAnchor(anchorDate, gran)];
    }

    final Set<DateTime> periodSet = {};
    for (var log in categoryLogs) {
      periodSet.add(getPeriodAnchor(log.startTime, gran));
    }

    final list = periodSet.toList()..sort((a, b) => a.compareTo(b));
    return list;
  }

  /// Formats the header label for the currently active period.
  static String formatPeriodLabel(
    DateTime date,
    CategoryDetailGranularity gran,
  ) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const shortMonths = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    switch (gran) {
      case CategoryDetailGranularity.week:
        final start = getStartOfWeek(date);
        final end = DateTime(start.year, start.month, start.day + 6);
        if (start.month == end.month) {
          return '${shortMonths[start.month - 1]} ${start.day} - ${end.day}';
        } else {
          return '${shortMonths[start.month - 1]} ${start.day} - ${shortMonths[end.month - 1]} ${end.day}';
        }
      case CategoryDetailGranularity.month:
        return '${months[date.month - 1]} ${date.year}';
      case CategoryDetailGranularity.year:
        return '${date.year}';
      case CategoryDetailGranularity.custom:
        return 'Custom Date Range';
      case CategoryDetailGranularity.all:
        return 'All Time History';
    }
  }

  /// Returns user-friendly label for granularity dropdown items.
  static String getGranularityDropdownLabel(CategoryDetailGranularity gran) {
    switch (gran) {
      case CategoryDetailGranularity.week:
        return 'By Week';
      case CategoryDetailGranularity.month:
        return 'By Month';
      case CategoryDetailGranularity.year:
        return 'By Year';
      case CategoryDetailGranularity.custom:
        return 'Custom Range';
      case CategoryDetailGranularity.all:
        return 'All Time';
    }
  }

  /// Formats duration into a readable string (e.g. '1h 30m' or '25m').
  static String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else {
      return '${minutes}m';
    }
  }

  /// Formats 24-hour time to 12-hour AM/PM string.
  static String formatTimeOfDay(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final amPm = time.hour >= 12 ? 'PM' : 'AM';
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute $amPm';
  }

  /// Formats date header for grouping activity logs (e.g. 'October 16').
  static String formatDateHeader(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final month = months[date.month - 1];
    return '$month ${date.day}';
  }

  /// Slices an activity crossing midnight into per-calendar-day slices.
  static List<ActivityLog> sliceActivityByDay(ActivityLog act) {
    final actStart = act.startTime;
    final actEnd = act.endTime ??
        DateTime(
          actStart.year,
          actStart.month,
          actStart.day,
          actStart.hour + 1,
          actStart.minute,
          actStart.second,
        );

    // If starts and ends on the same calendar day, no slicing needed
    if (actStart.year == actEnd.year &&
        actStart.month == actEnd.month &&
        actStart.day == actEnd.day) {
      return [act];
    }

    final slices = <ActivityLog>[];
    DateTime currentStart = actStart;

    while (currentStart.isBefore(actEnd)) {
      // Midnight of next calendar day (00:00:00)
      final nextMidnight = DateTime(
        currentStart.year,
        currentStart.month,
        currentStart.day + 1,
      );

      final currentEnd = actEnd.isBefore(nextMidnight) ? actEnd : nextMidnight;

      slices.add(ActivityLog(
        id: act.id,
        title: act.title,
        startTime: currentStart,
        endTime: currentEnd,
        description: act.description,
        color: act.color,
        labelId: act.labelId,
        labelName: act.labelName,
        labelNames: act.labelNames,
      ));

      currentStart = nextMidnight;
    }

    return slices;
  }

  /// Computes filtered logs, daily average (accounting for excluded dates),
  /// distribution bar chart series, and grouped history logs for a period.
  static CategoryDetailPeriodData computePeriodData({
    required List<ActivityLog> allActivities,
    required String categoryName,
    required CategoryDetailGranularity granularity,
    required DateTime targetPeriodDate,
    required Set<String> excludedDates,
    DateTimeRange? customDateRange,
    DateTime? referenceNow,
  }) {
    final normalizedCategory = categoryName.trim().toLowerCase();
    final slicedLogs = allActivities
        .where((act) => act.title.trim().toLowerCase() == normalizedCategory)
        .expand(sliceActivityByDay)
        .toList();

    final now = referenceNow ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final categoryLogs = slicedLogs.where((act) {
      final actStart = act.startTime;
      final actEnd = act.endTime ??
          DateTime(
            actStart.year,
            actStart.month,
            actStart.day,
            actStart.hour + 1,
            actStart.minute,
            actStart.second,
          );

      switch (granularity) {
        case CategoryDetailGranularity.week:
          final weekStart = getStartOfWeek(targetPeriodDate);
          final weekEnd =
              DateTime(weekStart.year, weekStart.month, weekStart.day + 7);
          return actStart.isBefore(weekEnd) && actEnd.isAfter(weekStart);

        case CategoryDetailGranularity.month:
          final monthStart =
              DateTime(targetPeriodDate.year, targetPeriodDate.month, 1);
          final monthEnd =
              DateTime(targetPeriodDate.year, targetPeriodDate.month + 1, 1);
          return actStart.isBefore(monthEnd) && actEnd.isAfter(monthStart);

        case CategoryDetailGranularity.year:
          final yearStart = DateTime(targetPeriodDate.year, 1, 1);
          final yearEnd = DateTime(targetPeriodDate.year + 1, 1, 1);
          return actStart.isBefore(yearEnd) && actEnd.isAfter(yearStart);

        case CategoryDetailGranularity.custom:
          final rawStart =
              customDateRange?.start ?? DateTime(now.year, now.month, now.day - 30);
          final rawEnd = customDateRange?.end ?? today;
          final start = DateTime(rawStart.year, rawStart.month, rawStart.day);
          final end = DateTime(rawEnd.year, rawEnd.month, rawEnd.day + 1);
          return actStart.isBefore(end) && actEnd.isAfter(start);

        case CategoryDetailGranularity.all:
          return true;
      }
    }).toList();

    // Sort logs descending by start time
    categoryLogs.sort((a, b) => b.startTime.compareTo(a.startTime));

    int totalCategoryMinutes = 0;
    for (var log in categoryLogs) {
      totalCategoryMinutes += log.duration.inMinutes;
    }
    final totalDuration = Duration(minutes: totalCategoryMinutes);

    // Compute earliest recorded month
    DateTime allTimeEarliest = categoryLogs.isEmpty
        ? DateTime(now.year, now.month, 1)
        : categoryLogs
            .map((l) => l.startTime)
            .reduce((a, b) => a.isBefore(b) ? a : b);
    allTimeEarliest = DateTime(allTimeEarliest.year, allTimeEarliest.month, 1);

    // Compute active period days and count excluded untracked days within period
    int activeDays = 1;
    int excludedCountInPeriod = 0;

    switch (granularity) {
      case CategoryDetailGranularity.week:
        final weekStart = getStartOfWeek(targetPeriodDate);
        final weekEnd =
            DateTime(weekStart.year, weekStart.month, weekStart.day + 6);
        final isCurrentWeek =
            !today.isBefore(weekStart) && !today.isAfter(weekEnd);
        activeDays = isCurrentWeek ? daysBetween(weekStart, today) + 1 : 7;
        for (int i = 0; i < activeDays; i++) {
          final day =
              DateTime(weekStart.year, weekStart.month, weekStart.day + i);
          if (excludedDates.contains(SettingsProvider.formatDateKey(day))) {
            excludedCountInPeriod++;
          }
        }
        break;

      case CategoryDetailGranularity.month:
        final daysInMonth =
            DateTime(targetPeriodDate.year, targetPeriodDate.month + 1, 0).day;
        final isCurrentMonth = today.year == targetPeriodDate.year &&
            today.month == targetPeriodDate.month;
        activeDays = isCurrentMonth ? today.day : daysInMonth;
        for (int i = 1; i <= activeDays; i++) {
          final day =
              DateTime(targetPeriodDate.year, targetPeriodDate.month, i);
          if (excludedDates.contains(SettingsProvider.formatDateKey(day))) {
            excludedCountInPeriod++;
          }
        }
        break;

      case CategoryDetailGranularity.year:
        final isLeapYear = (targetPeriodDate.year % 4 == 0 &&
                targetPeriodDate.year % 100 != 0) ||
            (targetPeriodDate.year % 400 == 0);
        final totalDaysInYear = isLeapYear ? 366 : 365;
        final isCurrentYear = today.year == targetPeriodDate.year;

        if (isCurrentYear) {
          final yearStart = DateTime(targetPeriodDate.year, 1, 1);
          activeDays = daysBetween(yearStart, today) + 1;
          for (final key in excludedDates) {
            if (key.startsWith('${targetPeriodDate.year}-')) {
              try {
                final parts = key.split('-');
                final d = DateTime(
                  int.parse(parts[0]),
                  int.parse(parts[1]),
                  int.parse(parts[2]),
                );
                if (!d.isAfter(today)) {
                  excludedCountInPeriod++;
                }
              } catch (_) {}
            }
          }
        } else {
          activeDays = totalDaysInYear;
          for (final key in excludedDates) {
            if (key.startsWith('${targetPeriodDate.year}-')) {
              excludedCountInPeriod++;
            }
          }
        }
        break;

      case CategoryDetailGranularity.custom:
        final rawStart =
            customDateRange?.start ?? DateTime(now.year, now.month, now.day - 30);
        final rawEnd = customDateRange?.end ?? today;
        final start = DateTime(rawStart.year, rawStart.month, rawStart.day);
        final end = DateTime(rawEnd.year, rawEnd.month, rawEnd.day);
        final isOngoing = !today.isBefore(start) && !today.isAfter(end);
        final effectiveEnd = isOngoing ? today : end;
        activeDays = max(1, daysBetween(start, effectiveEnd) + 1);
        for (int i = 0; i < activeDays; i++) {
          final day = DateTime(start.year, start.month, start.day + i);
          if (excludedDates.contains(SettingsProvider.formatDateKey(day))) {
            excludedCountInPeriod++;
          }
        }
        break;

      case CategoryDetailGranularity.all:
        final firstDate =
            categoryLogs.isEmpty ? today : categoryLogs.last.startTime;
        final cleanFirst =
            DateTime(firstDate.year, firstDate.month, firstDate.day);
        activeDays = max(1, daysBetween(cleanFirst, today) + 1);
        for (int i = 0; i < activeDays; i++) {
          final day =
              DateTime(cleanFirst.year, cleanFirst.month, cleanFirst.day + i);
          if (excludedDates.contains(SettingsProvider.formatDateKey(day))) {
            excludedCountInPeriod++;
          }
        }
        break;
    }

    // Subtract excluded untracked days from active period days
    final effectiveDays = max(1, activeDays - excludedCountInPeriod);
    final dailyAvgMinutes = (totalCategoryMinutes / effectiveDays).round();

    // Build bar chart series data
    final Map<int, int> chartMinutes = {};
    int barCount = 7;

    if (granularity == CategoryDetailGranularity.week) {
      barCount = 7;
      for (int i = 1; i <= 7; i++) {
        chartMinutes[i] = 0;
      }
      for (var log in categoryLogs) {
        final weekday = log.startTime.weekday;
        if (weekday >= 1 && weekday <= 7) {
          chartMinutes[weekday] =
              (chartMinutes[weekday] ?? 0) + log.duration.inMinutes;
        }
      }
    } else if (granularity == CategoryDetailGranularity.month) {
      barCount =
          DateTime(targetPeriodDate.year, targetPeriodDate.month + 1, 0).day;
      for (int i = 1; i <= barCount; i++) {
        chartMinutes[i] = 0;
      }
      for (var log in categoryLogs) {
        final day = log.startTime.day;
        chartMinutes[day] = (chartMinutes[day] ?? 0) + log.duration.inMinutes;
      }
    } else if (granularity == CategoryDetailGranularity.year) {
      barCount = 12;
      for (int i = 1; i <= 12; i++) {
        chartMinutes[i] = 0;
      }
      for (var log in categoryLogs) {
        final month = log.startTime.month;
        chartMinutes[month] =
            (chartMinutes[month] ?? 0) + log.duration.inMinutes;
      }
    } else if (granularity == CategoryDetailGranularity.custom) {
      barCount = activeDays;
      for (int i = 1; i <= barCount; i++) {
        chartMinutes[i] = 0;
      }
      final rawStart =
          customDateRange?.start ?? DateTime(now.year, now.month, now.day - 30);
      final start = DateTime(rawStart.year, rawStart.month, rawStart.day);
      for (var log in categoryLogs) {
        final dayOffset = daysBetween(start, log.startTime) + 1;
        if (dayOffset >= 1 && dayOffset <= barCount) {
          chartMinutes[dayOffset] =
              (chartMinutes[dayOffset] ?? 0) + log.duration.inMinutes;
        }
      }
    } else {
      final nowMonth = DateTime(now.year, now.month, 1);
      barCount = max(
        1,
        (nowMonth.year - allTimeEarliest.year) * 12 +
            (nowMonth.month - allTimeEarliest.month) +
            1,
      );
      for (int i = 1; i <= barCount; i++) {
        chartMinutes[i] = 0;
      }
      for (var log in categoryLogs) {
        final monthOffset = (log.startTime.year - allTimeEarliest.year) * 12 +
            (log.startTime.month - allTimeEarliest.month) +
            1;
        if (monthOffset >= 1 && monthOffset <= barCount) {
          chartMinutes[monthOffset] =
              (chartMinutes[monthOffset] ?? 0) + log.duration.inMinutes;
        }
      }
    }

    final maxChartMinutes = chartMinutes.values.isEmpty
        ? 60
        : max(60, chartMinutes.values.reduce(max));

    // Group logs by date string header
    final Map<String, List<ActivityLog>> groupedLogs = {};
    for (var log in categoryLogs) {
      final key = formatDateHeader(log.startTime);
      groupedLogs.putIfAbsent(key, () => []).add(log);
    }

    return CategoryDetailPeriodData(
      categoryLogs: categoryLogs,
      groupedLogs: groupedLogs,
      totalDuration: totalDuration,
      dailyAvgMinutes: dailyAvgMinutes,
      excludedCountInPeriod: excludedCountInPeriod,
      allTimeEarliest: allTimeEarliest,
      chartMinutes: chartMinutes,
      barCount: barCount,
      maxChartMinutes: maxChartMinutes,
    );
  }
}
