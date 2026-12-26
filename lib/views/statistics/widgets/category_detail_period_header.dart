import 'package:flutter/material.dart';
import '../models/category_detail_types.dart';
import '../utils/category_detail_helper.dart';

/// Period navigation bar for standard granularities or custom date range display.
class CategoryDetailPeriodHeader extends StatelessWidget {
  final CategoryDetailGranularity granularity;
  final List<DateTime> availablePeriods;
  final int currentIndex;
  final DateTimeRange? customDateRange;
  final VoidCallback onPreviousPeriod;
  final VoidCallback onNextPeriod;
  final VoidCallback onEditCustomRange;

  const CategoryDetailPeriodHeader({
    super.key,
    required this.granularity,
    required this.availablePeriods,
    required this.currentIndex,
    required this.customDateRange,
    required this.onPreviousPeriod,
    required this.onNextPeriod,
    required this.onEditCustomRange,
  });

  @override
  Widget build(BuildContext context) {
    if (granularity == CategoryDetailGranularity.all) {
      return const SizedBox.shrink();
    }

    if (granularity == CategoryDetailGranularity.custom) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: Colors.white,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Icon(Icons.date_range, color: Color(0xFF1A73E8), size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                customDateRange != null
                    ? '${customDateRange!.start.month}/${customDateRange!.start.day} - ${customDateRange!.end.month}/${customDateRange!.end.day}'
                    : 'Custom Date Range',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.edit_calendar,
                color: Color(0xFF1A73E8),
                size: 20,
              ),
              onPressed: onEditCustomRange,
              tooltip: 'Change Custom Date Range',
            ),
          ],
        ),
      );
    }

    final activePeriodDate = availablePeriods[currentIndex];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: Colors.white,
      child: Row(
        children: [
          // Previous period navigation
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerLeft,
              child: currentIndex > 0
                  ? InkWell(
                      onTap: onPreviousPeriod,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.chevron_left,
                              size: 16,
                              color: Colors.black38,
                            ),
                            Flexible(
                              child: Text(
                                CategoryDetailHelper.formatPeriodLabel(
                                  availablePeriods[currentIndex - 1],
                                  granularity,
                                ),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.black38,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),

          // Current active period title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0),
            child: Text(
              CategoryDetailHelper.formatPeriodLabel(
                activePeriodDate,
                granularity,
              ),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              maxLines: 1,
            ),
          ),

          // Next period navigation
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerRight,
              child: currentIndex < availablePeriods.length - 1
                  ? InkWell(
                      onTap: onNextPeriod,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Flexible(
                              child: Text(
                                CategoryDetailHelper.formatPeriodLabel(
                                  availablePeriods[currentIndex + 1],
                                  granularity,
                                ),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.black38,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: Colors.black38,
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}
