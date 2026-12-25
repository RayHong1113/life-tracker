import 'package:flutter/material.dart';
import '../../../models/activity_label.dart';

/// Header and horizontally scrollable multi-select label chips for activity forms.
class ActivityLabelSelector extends StatelessWidget {
  final List<ActivityCategoryLabel> labels;
  final Set<String> selectedLabelNames;
  final VoidCallback onManageLabelsTap;
  final ValueChanged<String> onToggleLabel;

  const ActivityLabelSelector({
    super.key,
    required this.labels,
    required this.selectedLabelNames,
    required this.onManageLabelsTap,
    required this.onToggleLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onManageLabelsTap,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.local_offer, color: Color(0xFF00E676), size: 20),
                    SizedBox(width: 12),
                    Text(
                      'Labels',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Icon(Icons.chevron_right, color: Colors.white54, size: 20),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: labels.map((label) {
              final isSelected = selectedLabelNames.contains(label.name);
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: GestureDetector(
                  onTap: () => onToggleLabel(label.name),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF00C853)
                          : const Color(0xFF2C353D),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSelected) ...[
                          const Icon(Icons.check, color: Colors.white, size: 16),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          label.name,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.white70,
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
