import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/models/activity_label.dart';
import 'package:life_tracker/models/activity_log.dart';

void main() {
  test('Backup Serialization & Deserialization Test', () {
    final activity = ActivityLog(
      id: 'test_123',
      title: 'Coding',
      startTime: DateTime(2026, 8, 10, 23, 0),
      endTime: DateTime(2026, 8, 11, 1, 0),
      description: 'Test backup',
      labelId: 'Coding',
      labelName: 'Coding',
      labelNames: const ['Coding', 'Homework'],
    );

    final map = activity.toMap();
    expect(map['id'], 'test_123');
    expect(map['title'], 'Coding');

    final restored = ActivityLog.fromMap(map);
    expect(restored.id, 'test_123');
    expect(restored.title, 'Coding');
    expect(restored.startTime, DateTime(2026, 8, 10, 23, 0));
    expect(restored.endTime, DateTime(2026, 8, 11, 1, 0));
    expect(restored.labelId, 'Coding');
    expect(restored.labelName, 'Coding');
    expect(restored.labelNames, containsAll(['Coding', 'Homework']));
  });

  test('ActivityLog.copyWith preserves labels when category title/color changes', () {
    final original = ActivityLog(
      id: 'log_1',
      title: 'Study',
      startTime: DateTime(2026, 12, 24, 10, 0),
      endTime: DateTime(2026, 12, 24, 12, 0),
      description: 'Algorithms practice',
      color: const Color(0xFF188038),
      labelId: 'Coding',
      labelName: 'Coding',
      labelNames: const ['Coding', 'Homework'],
    );

    final updated = original.copyWith(
      title: 'Deep Study',
      color: const Color(0xFF1A73E8),
    );

    expect(updated.title, 'Deep Study');
    expect(updated.color, const Color(0xFF1A73E8));
    expect(updated.description, 'Algorithms practice');
    expect(updated.labelId, 'Coding');
    expect(updated.labelName, 'Coding');
    expect(updated.labelNames, ['Coding', 'Homework']);
  });

  test('ActivityCategoryLabel serialization round-trips for backup v2', () {
    final label = ActivityCategoryLabel(
      id: 'lbl_1',
      name: '📚 Reading',
      sortOrder: 3,
    );

    final restored = ActivityCategoryLabel.fromMap(label.toMap());
    expect(restored.id, 'lbl_1');
    expect(restored.name, '📚 Reading');
    expect(restored.sortOrder, 3);
  });
}
