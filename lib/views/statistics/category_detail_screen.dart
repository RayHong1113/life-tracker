import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/activity_category.dart';
import '../../providers/activity_provider.dart';
import '../../providers/settings_provider.dart';
import 'models/category_detail_types.dart';
import 'utils/category_detail_helper.dart';
import 'widgets/category_detail_bar_chart.dart';
import 'widgets/category_detail_history_list.dart';
import 'widgets/category_detail_labels_section.dart';
import 'widgets/category_detail_period_header.dart';
import 'widgets/category_detail_summary_card.dart';

// Re-export model for backwards compatibility with existing imports
export 'models/category_detail_types.dart';

/// Screen presenting in-depth analytics, distribution trends, sub-labels, and logs for a specific category.
class CategoryDetailScreen extends StatefulWidget {
  final ActivityCategory category;
  final DateTime initialAnchorDate;

  const CategoryDetailScreen({
    super.key,
    required this.category,
    required this.initialAnchorDate,
  });

  @override
  State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  CategoryDetailGranularity _granularity = CategoryDetailGranularity.week;
  late DateTime _anchorDate;
  PageController? _pageController;
  int _currentIndex = 0;
  DateTimeRange? _customDateRange;
  bool _initializedGranularity = false;

  @override
  void initState() {
    super.initState();
    _anchorDate = widget.initialAnchorDate;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedGranularity) {
      final settingsProvider =
          Provider.of<SettingsProvider>(context, listen: false);
      _granularity = settingsProvider.categoryDetailGranularity;
      _initializedGranularity = true;
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  /// Displays the custom date range picker dialog.
  Future<void> _selectCustomDateRange(BuildContext context) async {
    final now = DateTime.now();
    final initial = _customDateRange ??
        DateTimeRange(
          start: DateTime(now.year, now.month, now.day - 30),
          end: DateTime(now.year, now.month, now.day),
        );

    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme:
                ColorScheme.fromSeed(seedColor: const Color(0xFF1A73E8)),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _customDateRange = picked;
        _granularity = CategoryDetailGranularity.custom;
        _pageController?.dispose();
        _pageController = null;
      });
    }
  }

  Widget _buildGranularityMenu() {
    return Padding(
      padding: const EdgeInsets.only(right: 12.0),
      child: Center(
        child: PopupMenuButton<CategoryDetailGranularity>(
          onSelected: (val) async {
            final settingsProvider =
                Provider.of<SettingsProvider>(context, listen: false);
            if (val == CategoryDetailGranularity.custom) {
              await _selectCustomDateRange(context);
            } else {
              setState(() {
                _granularity = val;
                _pageController?.dispose();
                _pageController = null;
              });
            }
            await settingsProvider.setCategoryDetailGranularity(val);
          },
          offset: const Offset(0, 40),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  CategoryDetailHelper.getGranularityDropdownLabel(
                    _granularity,
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.arrow_drop_down,
                  color: Colors.black87,
                  size: 18,
                ),
              ],
            ),
          ),
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: CategoryDetailGranularity.week,
              child: Text('By weeks'),
            ),
            PopupMenuItem(
              value: CategoryDetailGranularity.month,
              child: Text('By months'),
            ),
            PopupMenuItem(
              value: CategoryDetailGranularity.year,
              child: Text('By years'),
            ),
            PopupMenuItem(
              value: CategoryDetailGranularity.all,
              child: Text('All time'),
            ),
            PopupMenuItem(
              value: CategoryDetailGranularity.custom,
              child: Text('Custom range'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodDetailContent(
    BuildContext context,
    ActivityProvider provider,
    DateTime targetPeriodDate,
  ) {
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final data = CategoryDetailHelper.computePeriodData(
      allActivities: provider.activities,
      categoryName: widget.category.name,
      granularity: _granularity,
      targetPeriodDate: targetPeriodDate,
      excludedDates: settingsProvider.excludedDates,
      customDateRange: _customDateRange,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          CategoryDetailSummaryCard(
            category: widget.category,
            totalDuration: data.totalDuration,
            dailyAvgMinutes: data.dailyAvgMinutes,
            excludedDaysCount: data.excludedCountInPeriod,
          ),
          const SizedBox(height: 16),
          CategoryDetailBarChart(
            granularity: _granularity,
            categoryColor: widget.category.color,
            targetPeriodDate: targetPeriodDate,
            allTimeEarliest: data.allTimeEarliest,
            customDateRange: _customDateRange,
            chartMinutes: data.chartMinutes,
            barCount: data.barCount,
            maxChartMinutes: data.maxChartMinutes,
          ),
          const SizedBox(height: 16),
          CategoryDetailLabelsSection(categoryLogs: data.categoryLogs),
          CategoryDetailHistoryList(
            categoryLogs: data.categoryLogs,
            groupedLogs: data.groupedLogs,
            category: widget.category,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ActivityProvider>(context);

    final availablePeriods = CategoryDetailHelper.getAvailablePeriods(
      provider.activities,
      _granularity,
      widget.category.name,
      _anchorDate,
    );

    final currentAnchor =
        CategoryDetailHelper.getPeriodAnchor(_anchorDate, _granularity);
    int matchedIdx = availablePeriods.indexWhere((p) => p == currentAnchor);
    if (matchedIdx == -1) {
      matchedIdx = availablePeriods.length - 1;
    }

    if (_pageController == null || _currentIndex >= availablePeriods.length) {
      _pageController?.dispose();
      _currentIndex = matchedIdx;
      _pageController = PageController(initialPage: _currentIndex);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.category.name,
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [_buildGranularityMenu()],
      ),
      body: Column(
        children: [
          CategoryDetailPeriodHeader(
            granularity: _granularity,
            availablePeriods: availablePeriods,
            currentIndex: _currentIndex,
            customDateRange: _customDateRange,
            onPreviousPeriod: () {
              _pageController?.previousPage(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            },
            onNextPeriod: () {
              _pageController?.nextPage(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            },
            onEditCustomRange: () => _selectCustomDateRange(context),
          ),
          Expanded(
            child: PageView.builder(
              key: ValueKey(_granularity),
              controller: _pageController,
              itemCount: availablePeriods.length,
              physics: (_granularity == CategoryDetailGranularity.all ||
                      _granularity == CategoryDetailGranularity.custom)
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              onPageChanged: (idx) {
                setState(() {
                  _currentIndex = idx;
                  _anchorDate = availablePeriods[idx];
                });
              },
              itemBuilder: (context, pageIdx) => _buildPeriodDetailContent(
                context,
                provider,
                availablePeriods[pageIdx],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
